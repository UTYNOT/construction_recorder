import Foundation

struct ProcoreProjectSummary: Identifiable, Sendable {
    let id: String
    let companyID: String
    let name: String
    let code: String
}

struct DirectoryPerson: Identifiable, Sendable {
    let id: String
    let name: String
    let role: String
}

struct RecordingSession: Sendable {
    let localID: UUID
    let startedAt: Date
    let fileURL: URL
}

struct TranscriptionResult: Sendable {
    let transcript: String
    let durationSeconds: Double
}

struct ExtractedRFIField: Identifiable, Sendable {
    let id = UUID()
    let key: String
    let label: String
    let value: String
    let source: RFIFieldSource
    let confidence: Double
    let isRequired: Bool
}

struct ProcoreContextResult: Sendable {
    let summary: String
    let sourceLabel: String
    let relatedRecordID: String?
}

struct ProcoreRFIStatusResult: Sendable {
    let status: RFIStatus
    let ballInCourt: String
    let responseText: String?
    let responseAuthor: String?
    let respondedAt: Date?
}

struct ProcoreRFINoteRequest: Sendable {
    let companyID: String
    let projectID: String
    let rfiID: String
    let note: String
    let idempotencyKey: String
}

struct SignedInUser: Sendable {
    let displayName: String
    let email: String
    let procoreUserID: String?
    let procoreCompanyID: String?
}

struct RFISubmitRequest: Sendable {
    let localID: UUID
    let idempotencyKey: String
    let subject: String
    let question: String
    let kind: RFIKind
    let dueDate: Date?
    let rfiManager: String
    let assignees: String
    let responsibleContractor: String
    let specification: String
    let drawing: String
    let location: String
    let costCode: String
    let costImpact: String
    let scheduleImpact: String
    let projectID: String?
    let companyID: String?
    let attachmentLocalIDs: [UUID]
    let acceptedAIContextRelatedRecordID: String?
    let loggedNote: String?

    init(
        localID: UUID,
        idempotencyKey: String,
        subject: String,
        question: String,
        kind: RFIKind = .question,
        dueDate: Date? = nil,
        rfiManager: String = "",
        assignees: String = "",
        responsibleContractor: String = "",
        specification: String = "",
        drawing: String = "",
        location: String = "",
        costCode: String = "",
        costImpact: String = "",
        scheduleImpact: String = "",
        projectID: String?,
        companyID: String?,
        attachmentLocalIDs: [UUID] = [],
        acceptedAIContextRelatedRecordID: String? = nil,
        loggedNote: String? = nil
    ) {
        self.localID = localID
        self.idempotencyKey = idempotencyKey
        self.subject = subject
        self.question = question
        self.kind = kind
        self.dueDate = dueDate
        self.rfiManager = rfiManager
        self.assignees = assignees
        self.responsibleContractor = responsibleContractor
        self.specification = specification
        self.drawing = drawing
        self.location = location
        self.costCode = costCode
        self.costImpact = costImpact
        self.scheduleImpact = scheduleImpact
        self.projectID = projectID
        self.companyID = companyID
        self.attachmentLocalIDs = attachmentLocalIDs
        self.acceptedAIContextRelatedRecordID = acceptedAIContextRelatedRecordID
        self.loggedNote = loggedNote
    }
}

struct SyncJobDraft: Sendable {
    let operation: SyncOperation
    let entityLocalID: UUID
    let idempotencyKey: String
    let payloadSummary: String
}

struct ProjectExtractionContext: Sendable {
    let projectName: String
    let projectCode: String
    let defaultRFIManager: String
}

protocol AuthService: Sendable {
    func signIn(displayName: String) async throws -> SignedInUser
    func signOut() async
}

protocol ProcoreAPIClient: Sendable {
    func fetchProjects() async throws -> [ProcoreProjectSummary]
    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson]
    func submitRFI(_ request: RFISubmitRequest) async throws -> String
    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult
    func logRFINote(_ request: ProcoreRFINoteRequest) async throws
}

protocol SyncService: Sendable {
    func enqueueCreateRFI(_ request: RFISubmitRequest) async throws -> SyncJobDraft
    func retry(jobID: UUID) async throws
}

protocol NetworkMonitor: Sendable {
    var isReachable: Bool { get async }
    func reachabilityUpdates() async -> AsyncStream<Bool>
}

protocol AudioRecorderService: Sendable {
    func requestMicrophoneAccess() async -> Bool
    func startRecording(projectID: UUID) async throws -> RecordingSession
    func stopRecording(session: RecordingSession) async throws -> URL
}

protocol SpeechTranscriptionService: Sendable {
    func transcribeAudio(at fileURL: URL) async throws -> TranscriptionResult
}

protocol RFIExtractionService: Sendable {
    func extractFields(from transcript: String, project: ProjectExtractionContext) async throws -> [ExtractedRFIField]
}

protocol ProcoreContextService: Sendable {
    func retrieveContext(for transcript: String, project: ProjectExtractionContext) async throws -> ProcoreContextResult
}

protocol AttachmentStore: Sendable {
    func persistAttachment(from sourceURL: URL, projectID: UUID) async throws -> URL
    func persistAttachmentData(_ data: Data, suggestedExtension: String, projectID: UUID) async throws -> URL
}
