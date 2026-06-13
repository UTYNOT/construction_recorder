import Foundation

struct BackendAPIService: ProcoreAPIClient, SpeechTranscriptionService, RFIExtractionService, ProcoreContextService {
    private let baseURL: URL
    private let urlSession: URLSession
    private let tokenStore: AuthTokenStore?
    private let jsonEncoder: JSONEncoder
    private let jsonDecoder: JSONDecoder

    init(baseURL: URL, urlSession: URLSession = .shared, tokenStore: AuthTokenStore? = nil) {
        self.baseURL = baseURL
        self.urlSession = urlSession
        self.tokenStore = tokenStore
        let jsonEncoder = JSONEncoder()
        jsonEncoder.dateEncodingStrategy = .iso8601
        self.jsonEncoder = jsonEncoder
        self.jsonDecoder = JSONDecoder()
    }

    func transcribeAudio(at fileURL: URL) async throws -> TranscriptionResult {
        var request = URLRequest(url: url(for: "/api/transcriptions"))
        let boundary = "Obli-\(UUID().uuidString)"
        let audioData = try Data(contentsOf: fileURL)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = multipartBody(
            fieldName: "audio",
            fileName: fileURL.lastPathComponent.isEmpty ? "voice-note.m4a" : fileURL.lastPathComponent,
            mimeType: mimeType(for: fileURL),
            data: audioData,
            boundary: boundary
        )

        let response: BackendTranscriptionResponse = try await decodedResponse(for: request)
        return TranscriptionResult(transcript: response.transcript, durationSeconds: response.durationSeconds)
    }

    func extractFields(from transcript: String, project: ProjectExtractionContext) async throws -> [ExtractedRFIField] {
        let body = ExtractionRequestBody(transcript: transcript, project: project)
        let response: BackendExtractionResponse = try await postJSON(path: "/api/rfi/extract", body: body)
        return response.fields.map(\.domainValue)
    }

    func retrieveContext(for transcript: String, project: ProjectExtractionContext) async throws -> ProcoreContextResult {
        let body = ExtractionRequestBody(transcript: transcript, project: project)
        let response: BackendContextResponse = try await postJSON(path: "/api/procore/context", body: body)
        return ProcoreContextResult(
            summary: response.summary,
            sourceLabel: response.sourceLabel,
            relatedRecordID: response.relatedRecordID
        )
    }

    func fetchProjects() async throws -> [ProcoreProjectSummary] {
        let request = URLRequest(url: url(for: "/api/procore/projects"))
        let response: BackendProjectsResponse = try await decodedResponse(for: request)
        return response.projects.map(\.domainValue)
    }

    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        var components = URLComponents(url: url(for: "/api/procore/directory"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: companyID),
            URLQueryItem(name: "project_id", value: projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        let response: BackendDirectoryResponse = try await decodedResponse(for: URLRequest(url: url))
        return response.people.map(\.domainValue)
    }

    func fetchRFIManagers(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        var components = URLComponents(url: url(for: "/api/procore/rfi-managers"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: companyID),
            URLQueryItem(name: "project_id", value: projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        let response: BackendDirectoryResponse = try await decodedResponse(for: URLRequest(url: url))
        return response.people.map(\.domainValue)
    }

    func submitRFI(_ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        var urlRequest = try jsonRequest(path: "/api/procore/rfis", body: RFISubmitRequestBody(request: request))
        urlRequest.setValue(request.idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        let response: BackendRFISubmitResponse = try await decodedResponse(for: urlRequest)
        return response.domainValue
    }

    func updateRFI(rfiID: String, _ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        var urlRequest = try jsonRequest(path: "/api/procore/rfis/\(rfiID)", body: RFISubmitRequestBody(request: request))
        urlRequest.httpMethod = "PUT"
        urlRequest.setValue(request.idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        let response: BackendRFISubmitResponse = try await decodedResponse(for: urlRequest)
        return response.domainValue
    }

    func uploadAttachment(_ request: ProcoreAttachmentUploadRequest) async throws -> ProcoreAttachmentUploadResult {
        var components = URLComponents(url: url(for: "/api/procore/rfis/\(request.rfiID)/attachments"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: request.companyID),
            URLQueryItem(name: "project_id", value: request.projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        let boundary = "Obli-\(UUID().uuidString)"
        let fileData = try Data(contentsOf: request.fileURL)
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue(request.idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        urlRequest.httpBody = multipartBody(
            fieldName: "attachment",
            fileName: request.fileURL.lastPathComponent.isEmpty ? "attachment" : request.fileURL.lastPathComponent,
            mimeType: request.mimeType,
            data: fileData,
            boundary: boundary
        )

        let response: BackendAttachmentUploadResponse = try await decodedResponse(for: urlRequest)
        return response.domainValue
    }

    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult {
        var components = URLComponents(url: url(for: "/api/procore/rfis/\(rfiID)/status"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: companyID),
            URLQueryItem(name: "project_id", value: projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        let response: BackendRFIStatusResponse = try await decodedResponse(for: URLRequest(url: url))
        return response.domainValue
    }

    func downloadRFIAttachment(companyID: String, projectID: String, rfiID: String, attachmentID: String, filename: String) async throws -> URL {
        var components = URLComponents(url: url(for: "/api/procore/rfis/\(rfiID)/attachments/\(attachmentID)"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: companyID),
            URLQueryItem(name: "project_id", value: projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        var baseRequest = URLRequest(url: url)
        baseRequest.timeoutInterval = 20 // fail fast instead of hanging on a stuck file
        let request = try await authenticated(baseRequest)
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw BackendAPIError.httpStatus(httpResponse.statusCode, body)
        }

        // Write to a per-attachment temp file so QuickLook gets a stable, named URL.
        let safeName = filename.isEmpty ? "attachment" : filename
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("rfi-attachments/\(attachmentID)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent(safeName)
        try data.write(to: fileURL, options: [.atomic])
        return fileURL
    }

    func logRFINote(_ request: ProcoreRFINoteRequest) async throws {
        var components = URLComponents(url: url(for: "/api/procore/rfis/\(request.rfiID)"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "company_id", value: request.companyID),
            URLQueryItem(name: "project_id", value: request.projectID),
        ]
        guard let url = components?.url else {
            throw BackendAPIError.invalidURL
        }

        var urlRequest = try jsonRequest(url: url, body: BackendRFINoteRequestBody(request: request))
        urlRequest.httpMethod = "PATCH"
        urlRequest.setValue(request.idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        try await emptyResponse(for: urlRequest)
    }

    private func postJSON<RequestBody: Encodable, ResponseBody: Decodable>(
        path: String,
        body: RequestBody
    ) async throws -> ResponseBody {
        try await decodedResponse(for: jsonRequest(path: path, body: body))
    }

    private func jsonRequest<RequestBody: Encodable>(path: String, body: RequestBody) throws -> URLRequest {
        try jsonRequest(url: url(for: path), body: body)
    }

    private func jsonRequest<RequestBody: Encodable>(url: URL, body: RequestBody) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try jsonEncoder.encode(body)
        return request
    }

    private func decodedResponse<ResponseBody: Decodable>(for request: URLRequest) async throws -> ResponseBody {
        let request = try await authenticated(request)
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw BackendAPIError.httpStatus(httpResponse.statusCode, body)
        }

        do {
            return try jsonDecoder.decode(ResponseBody.self, from: data)
        } catch {
            throw BackendAPIError.decodingFailed(error.localizedDescription)
        }
    }

    private func emptyResponse(for request: URLRequest) async throws {
        let request = try await authenticated(request)
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw BackendAPIError.httpStatus(httpResponse.statusCode, body)
        }
    }

    private func url(for path: String) -> URL {
        baseURL.appendingPathComponent(path.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
    }

    private func authenticated(_ request: URLRequest) async throws -> URLRequest {
        guard let tokenStore, request.value(forHTTPHeaderField: "Authorization") == nil else {
            return request
        }
        guard let token = try await tokenStore.load(), !token.isExpired() else {
            return request
        }
        var authenticatedRequest = request
        authenticatedRequest.setValue("Bearer \(token.value)", forHTTPHeaderField: "Authorization")
        return authenticatedRequest
    }

    private func multipartBody(
        fieldName: String,
        fileName: String,
        mimeType: String,
        data: Data,
        boundary: String
    ) -> Data {
        var body = Data()
        body.append("--\(boundary)\r\n")
        body.append("Content-Disposition: form-data; name=\"\(fieldName)\"; filename=\"\(fileName)\"\r\n")
        body.append("Content-Type: \(mimeType)\r\n\r\n")
        body.append(data)
        body.append("\r\n--\(boundary)--\r\n")
        return body
    }

    private func mimeType(for fileURL: URL) -> String {
        switch fileURL.pathExtension.lowercased() {
        case "m4a": "audio/mp4"
        case "wav": "audio/wav"
        case "mp3": "audio/mpeg"
        default: "application/octet-stream"
        }
    }
}

enum BackendAPIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int, String)
    case decodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "The backend URL could not be built."
        case .invalidResponse:
            "The backend returned an invalid response."
        case .httpStatus(let statusCode, let body):
            body.isEmpty ? "The backend returned HTTP \(statusCode)." : "The backend returned HTTP \(statusCode): \(body)"
        case .decodingFailed(let reason):
            "The backend response could not be read: \(reason)"
        }
    }
}

private struct ExtractionRequestBody: Encodable {
    let transcript: String
    let projectName: String
    let projectCode: String
    let defaultRFIManager: String
    let project: ProjectBody

    init(transcript: String, project: ProjectExtractionContext) {
        self.transcript = transcript
        self.projectName = project.projectName
        self.projectCode = project.projectCode
        self.defaultRFIManager = project.defaultRFIManager
        self.project = ProjectBody(project)
    }

    struct ProjectBody: Encodable {
        let name: String
        let code: String
        let defaultRFIManager: String

        init(_ project: ProjectExtractionContext) {
            self.name = project.projectName
            self.code = project.projectCode
            self.defaultRFIManager = project.defaultRFIManager
        }
    }
}

private struct RFISubmitRequestBody: Encodable {
    let localID: UUID
    let idempotencyKey: String
    let subject: String
    let question: String
    let kind: String
    let dueDate: Date?
    let rfiManager: String
    let rfiManagerProcoreID: String?
    let assignees: String
    let assigneeProcoreIDs: [String]
    let responsibleContractor: String
    let specification: String
    let drawing: String
    let location: String
    let costCode: String
    let costImpact: String
    let scheduleImpact: String
    let isPrivate: Bool
    let reference: String
    let rfiStage: String
    let numberPrefix: String
    let projectID: String?
    let companyID: String?
    let attachmentLocalIDs: [UUID]
    let acceptedAIContextRelatedRecordID: String?
    let loggedNote: String?

    init(request: RFISubmitRequest) {
        self.localID = request.localID
        self.idempotencyKey = request.idempotencyKey
        self.subject = request.subject
        self.question = request.question
        self.kind = request.kind.rawValue
        self.dueDate = request.dueDate
        self.rfiManager = request.rfiManager
        self.rfiManagerProcoreID = request.rfiManagerProcoreID
        self.assignees = request.assignees
        self.assigneeProcoreIDs = request.assigneeProcoreIDs
        self.responsibleContractor = request.responsibleContractor
        self.specification = request.specification
        self.drawing = request.drawing
        self.location = request.location
        self.costCode = request.costCode
        self.costImpact = request.costImpact
        self.scheduleImpact = request.scheduleImpact
        self.isPrivate = request.isPrivate
        self.reference = request.reference
        self.rfiStage = request.rfiStage
        self.numberPrefix = request.numberPrefix
        self.projectID = request.projectID
        self.companyID = request.companyID
        self.attachmentLocalIDs = request.attachmentLocalIDs
        self.acceptedAIContextRelatedRecordID = request.acceptedAIContextRelatedRecordID
        self.loggedNote = request.loggedNote
    }
}

private struct BackendRFINoteRequestBody: Encodable {
    let note: String
    let loggedNote: String
    let updateType: String

    init(request: ProcoreRFINoteRequest) {
        self.note = request.note
        self.loggedNote = request.note
        self.updateType = "field_note"
    }
}

private struct BackendTranscriptionResponse: Decodable {
    let transcript: String
    let durationSeconds: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        transcript = container.string(for: "transcript")
            ?? container.string(for: "text")
            ?? dataContainer?.string(for: "transcript")
            ?? dataContainer?.string(for: "text")
            ?? ""
        durationSeconds = container.double(for: "durationSeconds")
            ?? container.double(for: "duration")
            ?? dataContainer?.double(for: "durationSeconds")
            ?? dataContainer?.double(for: "duration")
            ?? 0
    }
}

private struct BackendExtractionResponse: Decodable {
    let fields: [BackendExtractedField]

    init(from decoder: Decoder) throws {
        if let array = try? [BackendExtractedField](from: decoder) {
            fields = array
            return
        }

        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        fields = container.fields(for: "fields")
            ?? container.fields(for: "rfiFields")
            ?? dataContainer?.fields(for: "fields")
            ?? dataContainer?.fields(for: "rfiFields")
            ?? []
    }
}

private struct BackendExtractedField: Decodable {
    let key: String
    let label: String
    let value: String
    let source: RFIFieldSource
    let confidence: Double
    let isRequired: Bool

    var domainValue: ExtractedRFIField {
        ExtractedRFIField(
            key: key,
            label: label.isEmpty ? key : label,
            value: value,
            source: source,
            confidence: confidence,
            isRequired: isRequired
        )
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        key = container.string(for: "key") ?? container.string(for: "name") ?? ""
        label = container.string(for: "label") ?? container.string(for: "title") ?? key
        value = container.string(for: "value") ?? container.string(for: "text") ?? ""
        source = RFIFieldSource.backendValue(container.string(for: "source"))
        confidence = container.double(for: "confidence") ?? 0
        isRequired = container.bool(for: "isRequired") ?? container.bool(for: "required") ?? false
    }
}

private struct BackendContextResponse: Decodable {
    let summary: String
    let sourceLabel: String
    let relatedRecordID: String?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        summary = container.string(for: "summary")
            ?? container.string(for: "answer")
            ?? dataContainer?.string(for: "summary")
            ?? dataContainer?.string(for: "answer")
            ?? ""
        sourceLabel = container.string(for: "sourceLabel")
            ?? container.string(for: "source")
            ?? dataContainer?.string(for: "sourceLabel")
            ?? dataContainer?.string(for: "source")
            ?? "Procore"
        relatedRecordID = container.string(for: "relatedRecordID")
            ?? container.string(for: "relatedRecordId")
            ?? dataContainer?.string(for: "relatedRecordID")
            ?? dataContainer?.string(for: "relatedRecordId")
    }
}

private struct BackendProjectsResponse: Decodable {
    let projects: [BackendProjectSummary]

    init(from decoder: Decoder) throws {
        if let array = try? [BackendProjectSummary](from: decoder) {
            projects = array
            return
        }

        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        projects = container.projects(for: "projects")
            ?? dataContainer?.projects(for: "projects")
            ?? dataContainer?.projects(for: "items")
            ?? []
    }
}

private struct BackendProjectSummary: Decodable {
    let id: String
    let companyID: String
    let name: String
    let code: String

    var domainValue: ProcoreProjectSummary {
        ProcoreProjectSummary(id: id, companyID: companyID, name: name, code: code)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        id = container.string(for: "id")
            ?? container.string(for: "projectID")
            ?? container.string(for: "projectId")
            ?? container.string(for: "procoreProjectID")
            ?? ""
        companyID = container.string(for: "companyID")
            ?? container.string(for: "companyId")
            ?? container.string(for: "procoreCompanyID")
            ?? ""
        name = container.string(for: "name") ?? "Unnamed project"
        code = container.string(for: "code") ?? container.string(for: "projectNumber") ?? id
    }
}

private struct BackendDirectoryResponse: Decodable {
    let people: [BackendDirectoryPerson]

    init(from decoder: Decoder) throws {
        if let array = try? [BackendDirectoryPerson](from: decoder) {
            people = array
            return
        }

        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        people = container.people(for: "people")
            ?? container.people(for: "directory")
            ?? dataContainer?.people(for: "people")
            ?? dataContainer?.people(for: "directory")
            ?? dataContainer?.people(for: "items")
            ?? []
    }
}

private struct BackendDirectoryPerson: Decodable {
    let id: String
    let name: String
    let role: String

    var domainValue: DirectoryPerson {
        DirectoryPerson(id: id, name: name, role: role)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        id = container.string(for: "id") ?? container.string(for: "userID") ?? container.string(for: "userId") ?? ""
        name = container.string(for: "name") ?? container.string(for: "fullName") ?? "Unnamed person"
        role = container.string(for: "role") ?? container.string(for: "title") ?? ""
    }
}

private struct BackendRFISubmitResponse: Decodable {
    let procoreID: String
    let procoreNumber: String

    var domainValue: ProcoreRFICreationResult {
        ProcoreRFICreationResult(
            procoreID: procoreID.isEmpty ? procoreNumber : procoreID,
            procoreNumber: procoreNumber
        )
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        let rfiContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "rfi")
        let dataRFIContainer = try? dataContainer?.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "rfi")
        procoreID = container.string(for: "procoreID")
            ?? container.string(for: "procoreId")
            ?? container.string(for: "id")
            ?? rfiContainer?.string(for: "procoreID")
            ?? rfiContainer?.string(for: "procoreId")
            ?? rfiContainer?.string(for: "id")
            ?? dataContainer?.string(for: "procoreID")
            ?? dataContainer?.string(for: "procoreId")
            ?? dataContainer?.string(for: "id")
            ?? dataRFIContainer?.string(for: "procoreID")
            ?? dataRFIContainer?.string(for: "procoreId")
            ?? dataRFIContainer?.string(for: "id")
            ?? ""
        procoreNumber = container.string(for: "procoreNumber")
            ?? container.string(for: "rfiNumber")
            ?? container.string(for: "number")
            ?? rfiContainer?.string(for: "number")
            ?? dataContainer?.string(for: "procoreNumber")
            ?? dataContainer?.string(for: "rfiNumber")
            ?? dataContainer?.string(for: "number")
            ?? dataRFIContainer?.string(for: "number")
            ?? ""
    }
}

private struct BackendAttachmentUploadResponse: Decodable {
    let procoreAttachmentID: String

    var domainValue: ProcoreAttachmentUploadResult {
        ProcoreAttachmentUploadResult(procoreAttachmentID: procoreAttachmentID)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        let attachmentContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "attachment")
        let dataAttachmentContainer = try? dataContainer?.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "attachment")
        procoreAttachmentID = container.string(for: "procoreAttachmentID")
            ?? container.string(for: "procoreAttachmentId")
            ?? container.string(for: "attachmentID")
            ?? container.string(for: "attachmentId")
            ?? container.string(for: "id")
            ?? attachmentContainer?.string(for: "procoreAttachmentID")
            ?? attachmentContainer?.string(for: "procoreAttachmentId")
            ?? attachmentContainer?.string(for: "attachmentID")
            ?? attachmentContainer?.string(for: "attachmentId")
            ?? attachmentContainer?.string(for: "id")
            ?? dataContainer?.string(for: "procoreAttachmentID")
            ?? dataContainer?.string(for: "procoreAttachmentId")
            ?? dataContainer?.string(for: "attachmentID")
            ?? dataContainer?.string(for: "attachmentId")
            ?? dataContainer?.string(for: "id")
            ?? dataAttachmentContainer?.string(for: "procoreAttachmentID")
            ?? dataAttachmentContainer?.string(for: "procoreAttachmentId")
            ?? dataAttachmentContainer?.string(for: "attachmentID")
            ?? dataAttachmentContainer?.string(for: "attachmentId")
            ?? dataAttachmentContainer?.string(for: "id")
            ?? ""
    }
}

private struct BackendThreadEntry: Decodable {
    let domainValue: RFIThreadEntry

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let attachments = (try? container.decodeIfPresent([BackendResponseAttachment].self, forKey: AnyCodingKey(stringValue: "attachments")))
            .flatMap { $0 }?.map(\.domainValue) ?? []
        domainValue = RFIThreadEntry(
            id: container.string(for: "id") ?? UUID().uuidString,
            author: container.string(for: "author") ?? "",
            body: container.string(for: "body") ?? "",
            createdAt: container.date(for: "createdAt") ?? container.date(for: "created_at"),
            isQuestion: container.bool(for: "isQuestion") ?? container.bool(for: "is_question") ?? false,
            attachments: attachments
        )
    }
}

private struct BackendResponseAttachment: Decodable {
    let domainValue: RFIResponseAttachment

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let filename = container.string(for: "filename") ?? container.string(for: "name") ?? "attachment"
        domainValue = RFIResponseAttachment(
            id: container.string(for: "id") ?? "",
            filename: filename,
            contentType: container.string(for: "contentType") ?? container.string(for: "content_type") ?? "",
            viewable: container.bool(for: "viewable") ?? true
        )
    }
}

private struct BackendRFIStatusResponse: Decodable {
    let status: RFIStatus
    let ballInCourt: String
    let responseText: String?
    let responseAuthor: String?
    let respondedAt: Date?
    let thread: [RFIThreadEntry]

    var domainValue: ProcoreRFIStatusResult {
        ProcoreRFIStatusResult(
            status: status,
            ballInCourt: ballInCourt,
            responseText: responseText,
            responseAuthor: responseAuthor,
            respondedAt: respondedAt,
            thread: thread
        )
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        let rfiContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "rfi")
        let dataRFIContainer = try? dataContainer?.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "rfi")

        let threadEntries = (try? container.decodeIfPresent([BackendThreadEntry].self, forKey: AnyCodingKey(stringValue: "thread")))
            ?? (dataContainer.flatMap { try? $0.decodeIfPresent([BackendThreadEntry].self, forKey: AnyCodingKey(stringValue: "thread")) })
            ?? nil
        thread = threadEntries?.map(\.domainValue) ?? []

        status = RFIStatus.backendValue(
            container.string(for: "status")
                ?? rfiContainer?.string(for: "status")
                ?? dataContainer?.string(for: "status")
                ?? dataRFIContainer?.string(for: "status")
        )
        ballInCourt = container.string(for: "ballInCourt")
            ?? container.string(for: "ball_in_court")
            ?? rfiContainer?.string(for: "ballInCourt")
            ?? rfiContainer?.string(for: "ball_in_court")
            ?? dataContainer?.string(for: "ballInCourt")
            ?? dataContainer?.string(for: "ball_in_court")
            ?? dataRFIContainer?.string(for: "ballInCourt")
            ?? dataRFIContainer?.string(for: "ball_in_court")
            ?? ""
        responseText = container.string(for: "responseText")
            ?? container.string(for: "response")
            ?? rfiContainer?.string(for: "responseText")
            ?? rfiContainer?.string(for: "response")
            ?? dataContainer?.string(for: "responseText")
            ?? dataContainer?.string(for: "response")
            ?? dataRFIContainer?.string(for: "responseText")
            ?? dataRFIContainer?.string(for: "response")
        responseAuthor = container.string(for: "responseAuthor")
            ?? container.string(for: "response_author")
            ?? rfiContainer?.string(for: "responseAuthor")
            ?? rfiContainer?.string(for: "response_author")
            ?? dataContainer?.string(for: "responseAuthor")
            ?? dataContainer?.string(for: "response_author")
            ?? dataRFIContainer?.string(for: "responseAuthor")
            ?? dataRFIContainer?.string(for: "response_author")
        respondedAt = container.date(for: "respondedAt")
            ?? container.date(for: "responded_at")
            ?? rfiContainer?.date(for: "respondedAt")
            ?? rfiContainer?.date(for: "responded_at")
            ?? dataContainer?.date(for: "respondedAt")
            ?? dataContainer?.date(for: "responded_at")
            ?? dataRFIContainer?.date(for: "respondedAt")
            ?? dataRFIContainer?.date(for: "responded_at")
    }
}

private struct AnyCodingKey: CodingKey, ExpressibleByStringLiteral {
    let stringValue: String
    let intValue: Int?

    init(stringLiteral value: String) {
        self.stringValue = value
        self.intValue = nil
    }

    init(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }

    init(intValue: Int) {
        self.stringValue = String(intValue)
        self.intValue = intValue
    }
}

private extension KeyedDecodingContainer where K == AnyCodingKey {
    func string(for key: String) -> String? {
        if let value = try? decodeIfPresent(String.self, forKey: AnyCodingKey(stringValue: key)) {
            return value
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: AnyCodingKey(stringValue: key)) {
            return String(intValue)
        }
        return nil
    }

    func double(for key: String) -> Double? {
        if let value = try? decodeIfPresent(Double.self, forKey: AnyCodingKey(stringValue: key)) {
            return value
        }
        if let stringValue = string(for: key), let value = Double(stringValue) {
            return value
        }
        return nil
    }

    func bool(for key: String) -> Bool? {
        if let value = try? decodeIfPresent(Bool.self, forKey: AnyCodingKey(stringValue: key)) {
            return value
        }
        if let stringValue = string(for: key)?.lowercased() {
            return ["true", "yes", "1"].contains(stringValue)
        }
        return nil
    }

    func date(for key: String) -> Date? {
        guard let stringValue = string(for: key) else {
            return nil
        }
        if let date = ISO8601DateFormatter().date(from: stringValue) {
            return date
        }
        if let interval = TimeInterval(stringValue) {
            return Date(timeIntervalSince1970: interval)
        }
        return nil
    }

    func fields(for key: String) -> [BackendExtractedField]? {
        try? decodeIfPresent([BackendExtractedField].self, forKey: AnyCodingKey(stringValue: key))
    }

    func projects(for key: String) -> [BackendProjectSummary]? {
        try? decodeIfPresent([BackendProjectSummary].self, forKey: AnyCodingKey(stringValue: key))
    }

    func people(for key: String) -> [BackendDirectoryPerson]? {
        try? decodeIfPresent([BackendDirectoryPerson].self, forKey: AnyCodingKey(stringValue: key))
    }
}

private extension Data {
    mutating func append(_ string: String) {
        append(Data(string.utf8))
    }
}

private extension RFIFieldSource {
    static func backendValue(_ value: String?) -> RFIFieldSource {
        switch value?.lowercased().replacingOccurrences(of: "-", with: "_").replacingOccurrences(of: " ", with: "_") {
        case "from_note", "voice", "transcript":
            .fromNote
        case "procore":
            .procore
        case "email":
            .email
        case "edited", "user":
            .edited
        case "required":
            .required
        default:
            .obli
        }
    }
}

private extension RFIStatus {
    static func backendValue(_ value: String?) -> RFIStatus {
        switch value?.lowercased().replacingOccurrences(of: "-", with: "_").replacingOccurrences(of: " ", with: "_") {
        case "draft":
            .draft
        case "in_review", "review":
            .inReview
        case "ready_to_sync", "pending_sync":
            .readyToSync
        case "syncing":
            .syncing
        case "synced":
            .synced
        case "sync_failed", "failed":
            .syncFailed
        case "awaiting_response", "open", "submitted":
            .awaitingResponse
        case "responded", "answered", "response_received":
            .responded
        case "closed":
            .closed
        default:
            .awaitingResponse
        }
    }
}
