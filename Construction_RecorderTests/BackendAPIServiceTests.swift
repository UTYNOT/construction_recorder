import Foundation
import Testing
@testable import Construction_Recorder

@Suite(.serialized)
struct BackendAPIServiceTests {
    @Test func transcribeAudioUploadsMultipartAndDecodesFlexibleResponse() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/transcriptions")
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Content-Type")?.contains("multipart/form-data") == true)
            #expect(String(data: request.httpBodyStreamData, encoding: .utf8)?.contains("voice-note.m4a") == true)

            return jsonResponse(#"{"text":"Grid C4 rebar conflict","duration":12.5}"#)
        }
        let audioURL = FileManager.default.temporaryDirectory.appendingPathComponent("voice-note.m4a")
        try Data("audio-bytes".utf8).write(to: audioURL)

        let result = try await service.transcribeAudio(at: audioURL)

        #expect(result.transcript == "Grid C4 rebar conflict")
        #expect(result.durationSeconds == 12.5)
    }

    @Test func extractFieldsPostsProjectContextAndMapsSources() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/rfi/extract")
            #expect(request.httpMethod == "POST")
            #expect(String(data: request.httpBodyStreamData, encoding: .utf8)?.contains("Mercer Tower") == true)

            return jsonResponse("""
            {
              "fields": [
                {"key":"subject","label":"Subject","value":"Rebar conflict","source":"from_note","confidence":0.91,"required":true},
                {"key":"rfiManager","label":"RFI manager","value":"Nora Kim","source":"procore","confidence":1,"isRequired":true}
              ]
            }
            """)
        }

        let fields = try await service.extractFields(
            from: "Need direction on rebar conflict.",
            project: ProjectExtractionContext(projectName: "Mercer Tower", projectCode: "MER-L2", defaultRFIManager: "Nora Kim")
        )

        #expect(fields.count == 2)
        #expect(fields[0].source == .fromNote)
        #expect(fields[1].source == .procore)
        #expect(fields[1].isRequired)
    }

    @Test func procoreRequestsUseExpectedEndpointsAndIdempotencyHeader() async throws {
        var seenPaths: [String] = []
        let service = makeService { request in
            seenPaths.append(request.url?.path ?? "")

            switch request.url?.path {
            case "/api/procore/projects":
                return jsonResponse(#"{"projects":[{"id":"P-2184","companyID":"C-117","name":"Mercer Tower","code":"MER-L2"}]}"#)
            case "/api/procore/directory":
                #expect(request.url?.query?.contains("company_id=C-117") == true)
                #expect(request.url?.query?.contains("project_id=P-2184") == true)
                return jsonResponse(#"{"people":[{"id":"D-1","name":"Nora Kim","role":"RFI manager"}]}"#)
            case "/api/procore/rfis":
                #expect(request.httpMethod == "POST")
                #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == "stable-key")
                let body = String(data: request.httpBodyStreamData, encoding: .utf8)
                #expect(body?.contains("Rebar conflict") == true)
                #expect(body?.contains("Nora Kim") == true)
                #expect(body?.contains("D-1") == true)
                #expect(body?.contains("Elena Voss") == true)
                #expect(body?.contains("D-2") == true)
                return jsonResponse(#"{"rfi":{"id":928812,"number":"RFI-777"}}"#)
            default:
                Issue.record("Unexpected request path: \(request.url?.path ?? "nil")")
                return jsonResponse(#"{}"#, statusCode: 404)
            }
        }

        let projects = try await service.fetchProjects()
        let directory = try await service.fetchDirectory(companyID: "C-117", projectID: "P-2184")
        let creation = try await service.submitRFI(
            RFISubmitRequest(
                localID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                idempotencyKey: "stable-key",
                subject: "Rebar conflict",
                question: "Confirm direction.",
                dueDate: Date(timeIntervalSince1970: 1_767_139_200),
                rfiManager: "Nora Kim",
                rfiManagerProcoreID: "D-1",
                assignees: "Elena Voss",
                assigneeProcoreIDs: ["D-2"],
                specification: "03 30 00",
                drawing: "S-204",
                location: "Grid C4",
                projectID: "P-2184",
                companyID: "C-117"
            )
        )

        #expect(projects.first?.id == "P-2184")
        #expect(directory.first?.name == "Nora Kim")
        #expect(creation.procoreID == "928812")
        #expect(creation.procoreNumber == "RFI-777")
        #expect(seenPaths == ["/api/procore/projects", "/api/procore/directory", "/api/procore/rfis"])
    }

    @Test func uploadAttachmentPostsMultipartAndDecodesID() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/procore/rfis/928812/attachments")
            #expect(request.url?.query?.contains("company_id=C-117") == true)
            #expect(request.url?.query?.contains("project_id=P-2184") == true)
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Content-Type")?.contains("multipart/form-data") == true)
            #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == "attachment-key")
            let body = String(data: request.httpBodyStreamData, encoding: .utf8)
            #expect(body?.contains("photo.jpg") == true)
            #expect(body?.contains("image/jpeg") == true)

            return jsonResponse(#"{"data":{"attachment":{"id":"ATT-777"}}}"#)
        }
        let photoURL = FileManager.default.temporaryDirectory.appendingPathComponent("photo.jpg")
        try Data("image-bytes".utf8).write(to: photoURL)

        let result = try await service.uploadAttachment(
            ProcoreAttachmentUploadRequest(
                companyID: "C-117",
                projectID: "P-2184",
                rfiID: "928812",
                attachmentLocalID: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                fileURL: photoURL,
                mimeType: "image/jpeg",
                idempotencyKey: "attachment-key"
            )
        )

        #expect(result.procoreAttachmentID == "ATT-777")
    }

    @Test func procoreStatusDecodesResponseAndUsesQueryIDs() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/procore/rfis/928812/status")
            #expect(request.url?.query?.contains("company_id=C-117") == true)
            #expect(request.url?.query?.contains("project_id=P-2184") == true)

            return jsonResponse("""
            {
              "data": {
                "status": "answered",
                "ball_in_court": "Sam Carter",
                "response": "Proceed with revised embed plate placement.",
                "response_author": "Elena Voss",
                "responded_at": "2026-01-01T12:00:00Z"
              }
            }
            """)
        }

        let status = try await service.fetchRFIStatus(companyID: "C-117", projectID: "P-2184", rfiID: "928812")

        #expect(status.status == .responded)
        #expect(status.ballInCourt == "Sam Carter")
        #expect(status.responseText == "Proceed with revised embed plate placement.")
        #expect(status.responseAuthor == "Elena Voss")
        #expect(status.respondedAt != nil)
    }

    @Test func logRFINotePatchesExistingRFI() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/procore/rfis/928812")
            #expect(request.url?.query?.contains("company_id=C-117") == true)
            #expect(request.url?.query?.contains("project_id=P-2184") == true)
            #expect(request.httpMethod == "PATCH")
            #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == "note-key")
            let body = String(data: request.httpBodyStreamData, encoding: .utf8)
            #expect(body?.contains("AI context missed the revised embed detail.") == true)
            #expect(body?.contains("field_note") == true)

            return jsonResponse(#"{"ok":true}"#)
        }

        try await service.logRFINote(
            ProcoreRFINoteRequest(
                companyID: "C-117",
                projectID: "P-2184",
                rfiID: "928812",
                note: "AI context missed the revised embed detail.",
                idempotencyKey: "note-key"
            )
        )
    }

    @Test func procoreContextDecodesNestedResponse() async throws {
        let service = makeService { request in
            #expect(request.url?.path == "/api/procore/context")
            return jsonResponse(#"{"data":{"summary":"Similar RFI found","sourceLabel":"Procore RFI log","relatedRecordID":"RFI-0417"}}"#)
        }

        let context = try await service.retrieveContext(
            for: "Check similar RFI.",
            project: ProjectExtractionContext(projectName: "Mercer Tower", projectCode: "MER-L2", defaultRFIManager: "Nora Kim")
        )

        #expect(context.summary == "Similar RFI found")
        #expect(context.sourceLabel == "Procore RFI log")
        #expect(context.relatedRecordID == "RFI-0417")
    }

    private func makeService(
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> BackendAPIService {
        MockURLProtocol.handler = handler
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return BackendAPIService(
            baseURL: URL(string: "http://127.0.0.1:8791")!,
            urlSession: URLSession(configuration: configuration)
        )
    }

    private func jsonResponse(_ json: String, statusCode: Int = 200) -> (HTTPURLResponse, Data) {
        (
            HTTPURLResponse(
                url: URL(string: "http://127.0.0.1:8791")!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!,
            Data(json.utf8)
        )
    }
}

private final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: BackendAPIError.invalidResponse)
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private extension URLRequest {
    var httpBodyStreamData: Data {
        if let httpBody {
            return httpBody
        }
        guard let httpBodyStream else {
            return Data()
        }
        httpBodyStream.open()
        defer { httpBodyStream.close() }

        var data = Data()
        let bufferSize = 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while httpBodyStream.hasBytesAvailable {
            let count = httpBodyStream.read(buffer, maxLength: bufferSize)
            if count <= 0 {
                break
            }
            data.append(buffer, count: count)
        }
        return data
    }
}
