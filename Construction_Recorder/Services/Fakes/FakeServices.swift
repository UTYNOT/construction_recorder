import Foundation

struct FakeAuthService: AuthService {
    func signIn(displayName: String) async throws -> SignedInUser {
        SignedInUser(
            displayName: displayName.isEmpty ? "Sam Carter" : displayName,
            email: "sam.carter@example.com",
            procoreUserID: "U-204",
            procoreCompanyID: "C-117"
        )
    }

    func signOut() async {}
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

    func submitRFI(_ request: RFISubmitRequest) async throws -> String {
        let checksum = request.idempotencyKey.unicodeScalars.reduce(0) { partial, scalar in
            (partial + Int(scalar.value)) % 900
        }
        let suffix = checksum + 100
        return "RFI-\(suffix)"
    }

    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult {
        ProcoreRFIStatusResult(
            status: .responded,
            ballInCourt: "Sam Carter",
            responseText: "Proceed by adjusting the rebar around the embed plate per S-204 Rev 3. Notify the structural engineer before the pour if field dimensions differ.",
            responseAuthor: "Elena Voss · Structural engineer",
            respondedAt: Date()
        )
    }

    func logRFINote(_ request: ProcoreRFINoteRequest) async throws {}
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

    func stopRecording(session: RecordingSession) async throws -> URL {
        session.fileURL
    }
}

struct FakeSpeechTranscriptionService: SpeechTranscriptionService {
    func transcribeAudio(at fileURL: URL) async throws -> TranscriptionResult {
        TranscriptionResult(
            transcript: "North stair landing, grid C4, level two. Rebar is clashing with the embed plate before the pour.",
            durationSeconds: 37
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
