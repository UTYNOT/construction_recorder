import Foundation

extension ProcessInfo {
    var isObliTestMode: Bool {
        environment["XCTestConfigurationFilePath"] != nil ||
            environment["OBLI_TEST_MODE"] == "1" ||
            arguments.contains("-OBLITestMode")
    }

    var isObliProcoreEnabled: Bool {
        let value = environment["OBLI_PROCORE_ENABLED"]?.lowercased()
        if value == "0" || value == "false" || arguments.contains("-OBLIProcoreDisabled") {
            return false
        }
        if value == "1" || value == "true" || arguments.contains("-OBLIProcoreEnabled") {
            return true
        }
        // Default: Procore is the product's whole purpose, so it is on whenever the
        // backend is on and we are not running tests — instead of depending on the
        // scheme env var being applied to every run.
        return isObliBackendEnabled && !isObliTestMode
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
