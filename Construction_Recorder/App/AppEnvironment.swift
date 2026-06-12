import Foundation
import Observation

@Observable
final class AppEnvironment {
    let config: AppConfig
    let authService: AuthService
    let procoreAPIClient: ProcoreAPIClient
    let syncService: SyncService
    let networkMonitor: NetworkMonitor
    let audioRecorderService: AudioRecorderService
    let transcriptionService: SpeechTranscriptionService
    let extractionService: RFIExtractionService
    let contextService: ProcoreContextService
    let attachmentStore: AttachmentStore

    var currentUser: UserAccount?
    var selectedProjectID: UUID?

    init(
        config: AppConfig,
        authService: AuthService,
        procoreAPIClient: ProcoreAPIClient,
        syncService: SyncService,
        networkMonitor: NetworkMonitor,
        audioRecorderService: AudioRecorderService,
        transcriptionService: SpeechTranscriptionService,
        extractionService: RFIExtractionService,
        contextService: ProcoreContextService,
        attachmentStore: AttachmentStore
    ) {
        self.config = config
        self.authService = authService
        self.procoreAPIClient = procoreAPIClient
        self.syncService = syncService
        self.networkMonitor = networkMonitor
        self.audioRecorderService = audioRecorderService
        self.transcriptionService = transcriptionService
        self.extractionService = extractionService
        self.contextService = contextService
        self.attachmentStore = attachmentStore
    }

    static let preview = AppEnvironment(
        config: .localPreview,
        authService: FakeAuthService(),
        procoreAPIClient: FakeProcoreAPIClient(),
        syncService: FakeSyncService(),
        networkMonitor: FakeNetworkMonitor(),
        audioRecorderService: FakeAudioRecorderService(),
        transcriptionService: FakeSpeechTranscriptionService(),
        extractionService: FakeRFIExtractionService(),
        contextService: FakeProcoreContextService(),
        attachmentStore: FakeAttachmentStore()
    )

    static let live: AppEnvironment = {
        let config = AppConfig.localPreview
        let backendService = BackendAPIService(baseURL: config.apiBaseURL)
        return AppEnvironment(
            config: config,
            authService: FakeAuthService(),
            procoreAPIClient: backendService,
            syncService: FakeSyncService(),
            networkMonitor: LocalNetworkMonitorService(),
            audioRecorderService: LocalAudioRecorderService(),
            transcriptionService: backendService,
            extractionService: backendService,
            contextService: backendService,
            attachmentStore: LocalAttachmentStore()
        )
    }()
}
