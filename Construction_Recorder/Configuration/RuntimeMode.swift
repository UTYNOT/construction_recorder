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

    /// The Obli backend the app talks to. Precedence:
    ///   1. `OBLI_API_BASE_URL` env var — local runs / CI / tests / scheme overrides.
    ///   2. The `OBLI_API_BASE_URL` Info.plist key, driven by a per-configuration
    ///      build setting (Debug = localhost, Release = the hosted HTTPS backend),
    ///      so shipping to a deployed (e.g. Supabase-hosted) API is a config switch,
    ///      not a code change.
    ///   3. Localhost fallback so dev never crashes.
    /// The Info.plist value is guarded against the literal `$(OBLI_API_BASE_URL)`
    /// that ships when the build setting isn't defined.
    var obliAPIBaseURL: URL {
        APIBaseURLResolver.resolve(
            envValue: environment["OBLI_API_BASE_URL"],
            infoPlistValue: Bundle.main.object(forInfoDictionaryKey: "OBLI_API_BASE_URL") as? String
        )
    }
}

/// Pure resolution of the backend base URL so the precedence is unit-testable
/// without a process/bundle. See `ProcessInfo.obliAPIBaseURL` for the rationale.
enum APIBaseURLResolver {
    static let fallback = URL(string: "http://127.0.0.1:8787")!

    static func resolve(envValue: String?, infoPlistValue: String?) -> URL {
        if let envValue, let url = URL(string: envValue) {
            return url
        }
        // Guard the literal "$(OBLI_API_BASE_URL)" that ships if the per-config
        // build setting is missing — never treat that as a URL.
        if let value = infoPlistValue, !value.isEmpty, !value.hasPrefix("$("), let url = URL(string: value) {
            return url
        }
        return fallback
    }
}
