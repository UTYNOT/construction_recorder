import Foundation

struct FakeAuthService: AuthService {
    func startProcoreOAuth() async throws -> ProcoreOAuthStart {
        ProcoreOAuthStart(
            authorizationURL: URL(string: "obli://auth/procore/callback?code=preview")!,
            state: "preview"
        )
    }

    func completeProcoreOAuth(callbackURL: URL) async throws -> AuthSession {
        AuthSession(
            user: previewUser,
            expiresAt: Date().addingTimeInterval(60 * 60),
            isProcoreConnected: true
        )
    }

    func restoreSession() async throws -> AuthSession? {
        AuthSession(
            user: previewUser,
            expiresAt: Date().addingTimeInterval(60 * 60),
            isProcoreConnected: true
        )
    }

    func refreshSessionIfNeeded() async throws -> AuthSession? {
        try await restoreSession()
    }

    func signOut() async {}

    private var previewUser: SignedInUser {
        SignedInUser(
            displayName: "Sam Carter",
            email: "sam.carter@example.com",
            procoreUserID: "U-204",
            procoreCompanyID: "C-117"
        )
    }
}

struct FakeProcoreAPIClient: ProcoreAPIClient {
    func fetchProjects() async throws -> [ProcoreProjectSummary] {
        [
            ProcoreProjectSummary(id: "P-2184", companyID: "C-117", name: "Mercer Tower", code: "MER-L2"),
            ProcoreProjectSummary(id: "P-3021", companyID: "C-117", name: "Harbor Yard", code: "HY-SITE"),
        ]
    }

    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        [
            DirectoryPerson(id: "D-1", name: "Nora Kim", role: "RFI manager"),
            DirectoryPerson(id: "D-2", name: "Elena Voss", role: "Structural engineer"),
            DirectoryPerson(id: "D-3", name: "Marco Silva", role: "Electrical foreman"),
        ]
    }

    func fetchRFIManagers(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        [
            DirectoryPerson(id: "D-1", name: "Nora Kim", role: "RFI manager"),
            DirectoryPerson(id: "D-2", name: "Elena Voss", role: "Structural engineer"),
        ]
    }

    func submitRFI(_ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        let checksum = request.idempotencyKey.unicodeScalars.reduce(0) { partial, scalar in
            (partial + Int(scalar.value)) % 900
        }
        let suffix = checksum + 100
        return ProcoreRFICreationResult(procoreID: "fake-\(suffix)", procoreNumber: "RFI-\(suffix)")
    }

    func updateRFI(rfiID: String, _ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        ProcoreRFICreationResult(procoreID: rfiID, procoreNumber: request.subject)
    }

    func uploadAttachment(_ request: ProcoreAttachmentUploadRequest) async throws -> ProcoreAttachmentUploadResult {
        ProcoreAttachmentUploadResult(procoreAttachmentID: "ATT-\(request.attachmentLocalID.uuidString)")
    }

    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult {
        ProcoreRFIStatusResult(
            status: .responded,
            ballInCourt: "Sam Carter",
            responseText: "Proceed by adjusting the rebar around the embed plate per S-204 Rev 3. Notify the structural engineer before the pour if field dimensions differ.",
            responseAuthor: "Elena Voss · Structural engineer",
            respondedAt: Date(),
            thread: [
                RFIThreadEntry(id: "q1", author: "You", body: "Confirm rebar at embed plate.", createdAt: Date(), isQuestion: true),
                RFIThreadEntry(
                    id: "a1", author: "Elena Voss", body: "See marked-up detail.", createdAt: Date(), isQuestion: false,
                    attachments: [RFIResponseAttachment(id: "att1", filename: "S-204 Rev 3.pdf", contentType: "application/pdf")]
                ),
            ]
        )
    }

    func logRFINote(_ request: ProcoreRFINoteRequest) async throws {}

    func downloadRFIAttachment(companyID: String, projectID: String, rfiID: String, attachmentID: String, filename: String) async throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fake-attachments", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent(filename.isEmpty ? "attachment.txt" : filename)
        try Data("Fake attachment preview".utf8).write(to: fileURL, options: [.atomic])
        return fileURL
    }
}

struct DisabledProcoreAPIClient: ProcoreAPIClient {
    func fetchProjects() async throws -> [ProcoreProjectSummary] {
        []
    }

    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        []
    }

    func fetchRFIManagers(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        []
    }

    func submitRFI(_ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        throw DisabledProcoreAPIError.disabled
    }

    func updateRFI(rfiID: String, _ request: RFISubmitRequest) async throws -> ProcoreRFICreationResult {
        throw DisabledProcoreAPIError.disabled
    }

    func uploadAttachment(_ request: ProcoreAttachmentUploadRequest) async throws -> ProcoreAttachmentUploadResult {
        throw DisabledProcoreAPIError.disabled
    }

    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult {
        throw DisabledProcoreAPIError.disabled
    }

    func logRFINote(_ request: ProcoreRFINoteRequest) async throws {
        throw DisabledProcoreAPIError.disabled
    }

    func downloadRFIAttachment(companyID: String, projectID: String, rfiID: String, attachmentID: String, filename: String) async throws -> URL {
        throw DisabledProcoreAPIError.disabled
    }
}

enum DisabledProcoreAPIError: LocalizedError {
    case disabled

    var errorDescription: String? {
        "Procore is disabled for this run."
    }
}

struct FakeSyncService: SyncService {
    func enqueueCreateRFI(_ request: RFISubmitRequest) async throws -> SyncJobDraft {
        SyncJobDraft(
            operation: .createRFI,
            entityLocalID: request.localID,
            idempotencyKey: request.idempotencyKey,
            payloadSummary: "Create \(request.subject)"
        )
    }

    func retry(jobID: UUID) async throws {}
}

struct FakeNetworkMonitor: NetworkMonitor {
    var isReachable: Bool { get async { true } }

    func reachabilityUpdates() async -> AsyncStream<Bool> {
        AsyncStream { continuation in
            continuation.yield(true)
            continuation.finish()
        }
    }
}

struct FakeAudioRecorderService: AudioRecorderService {
    func requestMicrophoneAccess() async -> Bool { true }

    func startRecording(projectID: UUID) async throws -> RecordingSession {
        RecordingSession(
            localID: UUID(),
            startedAt: Date(),
            fileURL: URL(fileURLWithPath: "Application Support/VoiceNotes/preview-\(projectID.uuidString).m4a")
        )
    }

    func meterLevelUpdates() async -> AsyncStream<RecordingMeterLevel> {
        AsyncStream { continuation in
            [0.2, 0.5, 0.8, 0.35, 0.65].forEach {
                continuation.yield(RecordingMeterLevel(averagePower: Float(($0 * 60) - 60), peakPower: 0))
            }
            continuation.finish()
        }
    }

    func stopRecording(session: RecordingSession) async throws -> URL {
        session.fileURL
    }
}

actor FakeAudioPlaybackService: AudioPlaybackService {
    func play(url: URL) async throws {}
    func stop() async {}
}

struct FakeSpeechTranscriptionService: SpeechTranscriptionService {
    func transcribeAudio(at fileURL: URL) async throws -> TranscriptionResult {
        TranscriptionResult(
            transcript: "Mock transcription result. Enable the backend to replace this with an OpenAI transcript.",
            durationSeconds: 5
        )
    }
}

struct FakeRFIExtractionService: RFIExtractionService {
    func extractFields(from transcript: String, project: ProjectExtractionContext) async throws -> [ExtractedRFIField] {
        [
            ExtractedRFIField(key: "subject", label: "Subject", value: "Rebar conflict at north stair landing", source: .fromNote, confidence: 0.93, isRequired: true),
            ExtractedRFIField(key: "question", label: "Question", value: "Please confirm whether the rebar or embed plate should be adjusted before the pour.", source: .obli, confidence: 0.86, isRequired: true),
            ExtractedRFIField(key: "location", label: "Location", value: "Grid C4 / L2", source: .fromNote, confidence: 0.91, isRequired: false),
            ExtractedRFIField(key: "rfiManager", label: "RFI manager", value: project.defaultRFIManager, source: .procore, confidence: 1, isRequired: true),
            ExtractedRFIField(key: "assignees", label: "Assignees", value: "Elena Voss", source: .procore, confidence: 1, isRequired: true),
            ExtractedRFIField(key: "specification", label: "Specification", value: "03 30 00", source: .obli, confidence: 0.72, isRequired: false),
            ExtractedRFIField(key: "drawing", label: "Drawing", value: "S-204 Rev 3", source: .fromNote, confidence: 0.68, isRequired: false),
        ]
    }
}

struct FakeProcoreContextService: ProcoreContextService {
    func retrieveContext(for transcript: String, project: ProjectExtractionContext) async throws -> ProcoreContextResult {
        ProcoreContextResult(
            summary: "Found related Procore context for \(project.projectCode): drawing S-204 Rev 3 references the north stair landing embed plate, and RFI-0417 asked for similar pour coordination at grid C3.",
            sourceLabel: "Procore · Drawings + RFI log",
            relatedRecordID: "RFI-0417"
        )
    }
}

struct FakeAttachmentStore: AttachmentStore {
    func persistAttachment(from sourceURL: URL, projectID: UUID) async throws -> URL {
        sourceURL
    }

    func persistAttachmentData(_ data: Data, suggestedExtension: String, projectID: UUID) async throws -> URL {
        URL(fileURLWithPath: "Application Support/Attachments/\(projectID.uuidString).\(suggestedExtension)")
    }
}
