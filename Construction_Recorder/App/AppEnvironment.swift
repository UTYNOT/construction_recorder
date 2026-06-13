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
    let audioPlaybackService: AudioPlaybackService
    let transcriptionService: SpeechTranscriptionService
    let extractionService: RFIExtractionService
    let contextService: ProcoreContextService
    let attachmentStore: AttachmentStore

    var currentUser: UserAccount?
    var selectedProjectID: UUID?
    var authConnectionState: AuthConnectionState = .signedOut
    var authSessionExpiresAt: Date?

    init(
        config: AppConfig,
        authService: AuthService,
        procoreAPIClient: ProcoreAPIClient,
        syncService: SyncService,
        networkMonitor: NetworkMonitor,
        audioRecorderService: AudioRecorderService,
        audioPlaybackService: AudioPlaybackService,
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
        self.audioPlaybackService = audioPlaybackService
        self.transcriptionService = transcriptionService
        self.extractionService = extractionService
        self.contextService = contextService
        self.attachmentStore = attachmentStore
    }

    static func localMock(config: AppConfig = .localPreview) -> AppEnvironment {
        AppEnvironment(
            config: config,
            authService: FakeAuthService(),
            procoreAPIClient: FakeProcoreAPIClient(),
            syncService: FakeSyncService(),
            networkMonitor: FakeNetworkMonitor(),
            audioRecorderService: FakeAudioRecorderService(),
            audioPlaybackService: FakeAudioPlaybackService(),
            transcriptionService: FakeSpeechTranscriptionService(),
            extractionService: FakeRFIExtractionService(),
            contextService: FakeProcoreContextService(),
            attachmentStore: FakeAttachmentStore()
        )
    }

    static let preview = AppEnvironment.localMock(config: .localPreview)

    static let test = AppEnvironment.localMock(config: .test)

    static let live: AppEnvironment = {
        if ProcessInfo.processInfo.isObliTestMode {
            return .test
        }

        return live(config: .localPreview)
    }()

    static func live(config: AppConfig) -> AppEnvironment {

        if config.backendEnabled && !config.procoreEnabled {
            let backendService = BackendAPIService(baseURL: config.apiBaseURL)
            return AppEnvironment(
                config: config,
                authService: FakeAuthService(),
                procoreAPIClient: DisabledProcoreAPIClient(),
                syncService: FakeSyncService(),
                networkMonitor: LocalNetworkMonitorService(),
                audioRecorderService: LocalAudioRecorderService(),
                audioPlaybackService: LocalAudioPlaybackService(),
                transcriptionService: backendService,
                extractionService: backendService,
                contextService: backendService,
                attachmentStore: LocalAttachmentStore()
            )
        }

        guard config.procoreEnabled else {
            return .localMock(config: config)
        }

        let tokenStore = KeychainAuthTokenStore()
        let backendService = BackendAPIService(baseURL: config.apiBaseURL, tokenStore: tokenStore)
        let authService = BackendAuthService(baseURL: config.apiBaseURL, tokenStore: tokenStore)
        return AppEnvironment(
            config: config,
            authService: authService,
            procoreAPIClient: backendService,
            syncService: FakeSyncService(),
            networkMonitor: LocalNetworkMonitorService(),
            audioRecorderService: LocalAudioRecorderService(),
            audioPlaybackService: LocalAudioPlaybackService(),
            transcriptionService: backendService,
            extractionService: backendService,
            contextService: backendService,
            attachmentStore: LocalAttachmentStore()
        )
    }
}
