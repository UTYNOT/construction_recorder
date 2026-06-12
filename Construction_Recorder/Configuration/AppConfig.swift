import Foundation

struct AppConfig: Sendable {
    var appName: String
    var apiBaseURL: URL
    var procoreEnabled: Bool

    static let localPreview = AppConfig(
        appName: "Obli",
        apiBaseURL: URL(string: "http://127.0.0.1:8791")!,
        procoreEnabled: false
    )
}
