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

struct RecordingMeterLevel: Sendable {
    let averagePower: Float
    let peakPower: Float

    var normalized: Double {
        let clamped = min(0, max(-60, averagePower))
        return Double((clamped + 60) / 60)
    }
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
    let thread: [RFIThreadEntry]

    init(
        status: RFIStatus,
        ballInCourt: String,
        responseText: String?,
        responseAuthor: String?,
        respondedAt: Date?,
        thread: [RFIThreadEntry] = []
    ) {
        self.status = status
        self.ballInCourt = ballInCourt
        self.responseText = responseText
        self.responseAuthor = responseAuthor
        self.respondedAt = respondedAt
        self.thread = thread
    }
}

struct ProcoreRFICreationResult: Sendable {
    let procoreID: String
    let procoreNumber: String
}

struct ProcoreAttachmentUploadRequest: Sendable {
    let companyID: String
    let projectID: String
    let rfiID: String
    let attachmentLocalID: UUID
    let fileURL: URL
    let mimeType: String
    let idempotencyKey: String
}

struct ProcoreAttachmentUploadResult: Sendable {
    let procoreAttachmentID: String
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

struct StoredAuthToken: Codable, Equatable, Sendable {
    let value: String
    let expiresAt: Date?

    func isExpired(referenceDate: Date = Date(), leeway: TimeInterval = 60) -> Bool {
        guard let expiresAt else { return false }
        return expiresAt <= referenceDate.addingTimeInterval(leeway)
    }
}

struct ProcoreOAuthStart: Sendable {
    let authorizationURL: URL
    let state: String?
}

struct AuthSession: Sendable {
    let user: SignedInUser
    let expiresAt: Date?
    let isProcoreConnected: Bool
}

enum AuthConnectionState: Equatable, Sendable {
    case signedOut
    case connecting
    case connected
    case disconnected
    case expired
    case failed(String)
}

struct RFISubmitRequest: Sendable {
    let localID: UUID
    let idempotencyKey: String
    let subject: String
    let question: String
    let kind: RFIKind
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

    init(
        localID: UUID,
        idempotencyKey: String,
        subject: String,
        question: String,
        kind: RFIKind = .question,
        dueDate: Date? = nil,
        rfiManager: String = "",
        rfiManagerProcoreID: String? = nil,
        assignees: String = "",
        assigneeProcoreIDs: [String] = [],
        responsibleContractor: String = "",
        specification: String = "",
        drawing: String = "",
        location: String = "",
        costCode: String = "",
        costImpact: String = "",
        scheduleImpact: String = "",
        isPrivate: Bool = false,
        reference: String = "",
        rfiStage: String = "",
        numberPrefix: String = "",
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
        self.rfiManagerProcoreID = rfiManagerProcoreID
        self.assignees = assignees
        self.assigneeProcoreIDs = assigneeProcoreIDs
        self.responsibleContractor = responsibleContractor
        self.specification = specification
        self.drawing = drawing
        self.location = location
        self.costCode = costCode
        self.costImpact = costImpact
        self.scheduleImpact = scheduleImpact
        self.isPrivate = isPrivate
        self.reference = reference
        self.rfiStage = rfiStage
        self.numberPrefix = numberPrefix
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

protocol AuthTokenStore: Sendable {
    func save(_ token: StoredAuthToken) async throws
    func load() async throws -> StoredAuthToken?
    func clear() async throws
}

protocol AuthService: Sendable {
    func startProcoreOAuth() async throws -> ProcoreOAuthStart
    func completeProcoreOAuth(callbackURL: URL) async throws -> AuthSession
    func restoreSession() async throws -> AuthSession?
    func refreshSessionIfNeeded() async throws -> AuthSession?
    func signOut() async
}

protocol ProcoreAPIClient: Sendable {
    func fetchProjects() async throws -> [ProcoreProjectSummary]
    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson]
    func fetchRFIManagers(companyID: String, projectID: String) async throws -> [DirectoryPerson]
    func submitRFI(_ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult
    func updateRFI(rfiID: String, _ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult
    func uploadAttachment(_ request: ProcoreAttachmentUploadRequest) async throws -> ProcoreAttachmentUploadResult
    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult
    func logRFINote(_ request: ProcoreRFINoteRequest) async throws
    /// Downloads a thread attachment (office PDF/screenshot) via the backend proxy
    /// to a local temp file, returning its URL for QuickLook / inline display.
    func downloadRFIAttachment(companyID: String, projectID: String, rfiID: String, attachmentID: String, filename: String) async throws -> URL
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
    func meterLevelUpdates() async -> AsyncStream<RecordingMeterLevel>
    func stopRecording(session: RecordingSession) async throws -> URL
}

protocol AudioPlaybackService: Sendable {
    func play(url: URL) async throws
    func stop() async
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
