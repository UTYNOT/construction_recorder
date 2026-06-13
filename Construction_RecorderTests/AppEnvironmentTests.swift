import Foundation
import Testing
@testable import Construction_Recorder

struct AppEnvironmentTests {
    @Test func liveEnvironmentUsesTestServicesWhileRunningTests() {
        let environment = AppEnvironment.live

        #expect(environment.config.isTestMode)
        #expect(environment.config.backendEnabled == false)
        #expect(environment.config.procoreEnabled == false)
    }

    @Test func localPreviewUsesMockServicesWhileProcoreIsDisabled() async throws {
        let environment = AppEnvironment.localMock(config: .localPreview)
        let session = try await environment.authService.restoreSession()
        let projects = try await environment.procoreAPIClient.fetchProjects()

        #expect(environment.config.procoreEnabled == false)
        #expect(session?.user.email == "sam.carter@example.com")
        #expect(projects.isEmpty == false)
    }

    @Test func fakeAuthRestoresSessionWithoutProcoreLogin() async throws {
        let session = try await AppEnvironment.live.authService.restoreSession()

        #expect(session?.user.email == "sam.carter@example.com")
        #expect(session?.isProcoreConnected == true)
    }

    @Test func backendEnabledWithoutProcoreUsesBackendTranscriptionOnly() {
        let environment = AppEnvironment.live(
            config: AppConfig(
                appName: "Obli",
                apiBaseURL: URL(string: "http://127.0.0.1:8787")!,
                backendEnabled: true,
                procoreEnabled: false,
                isTestMode: false
            )
        )

        #expect(environment.config.backendEnabled)
        #expect(environment.config.procoreEnabled == false)
        #expect(environment.authService is FakeAuthService)
        #expect(environment.procoreAPIClient is DisabledProcoreAPIClient)
        #expect(environment.transcriptionService is BackendAPIService)
        #expect(environment.extractionService is BackendAPIService)
        #expect(environment.contextService is BackendAPIService)
    }

    @Test func procoreEnabledUsesBackendAuthAndProcoreClient() {
        let environment = AppEnvironment.live(
            config: AppConfig(
                appName: "Obli",
                apiBaseURL: URL(string: "http://127.0.0.1:8787")!,
                backendEnabled: false,
                procoreEnabled: true,
                isTestMode: false
            )
        )

        #expect(environment.config.procoreEnabled)
        #expect(environment.authService is BackendAuthService)
        #expect(environment.procoreAPIClient is BackendAPIService)
        #expect(environment.transcriptionService is BackendAPIService)
    }
}
