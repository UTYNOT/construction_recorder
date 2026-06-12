import Foundation

extension ProcessInfo {
    var isObliTestMode: Bool {
        environment["XCTestConfigurationFilePath"] != nil ||
            environment["OBLI_TEST_MODE"] == "1" ||
            arguments.contains("-OBLITestMode")
    }

    var isObliProcoreEnabled: Bool {
        environment["OBLI_PROCORE_ENABLED"] == "1" ||
            environment["OBLI_PROCORE_ENABLED"]?.lowercased() == "true" ||
            arguments.contains("-OBLIProcoreEnabled")
    }

    var isObliBackendEnabled: Bool {
        if environment["OBLI_BACKEND_ENABLED"] == "0" ||
            environment["OBLI_BACKEND_ENABLED"]?.lowercased() == "false" ||
            arguments.contains("-OBLIBackendDisabled") {
            return false
        }

        return !isObliTestMode
    }

    var obliAPIBaseURL: URL {
        if let value = environment["OBLI_API_BASE_URL"], let url = URL(string: value) {
            return url
        }
        return URL(string: "http://127.0.0.1:8787")!
    }
}
