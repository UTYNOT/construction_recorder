import Foundation

struct AppConfig: Sendable {
    var appName: String
    var apiBaseURL: URL
    var backendEnabled: Bool
    var procoreEnabled: Bool
    var isTestMode: Bool

    static var localPreview: AppConfig {
        AppConfig(
            appName: "Obli",
            apiBaseURL: ProcessInfo.processInfo.obliAPIBaseURL,
            backendEnabled: ProcessInfo.processInfo.isObliBackendEnabled,
            procoreEnabled: ProcessInfo.processInfo.isObliProcoreEnabled,
            isTestMode: false
        )
    }

    static let test = AppConfig(
        appName: "Obli",
        apiBaseURL: URL(string: "http://127.0.0.1:8787")!,
        backendEnabled: false,
        procoreEnabled: false,
        isTestMode: true
    )
}
