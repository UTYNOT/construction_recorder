import Foundation
import Testing
@testable import Construction_Recorder

struct AppConfigTests {
    @Test func envValueWins() {
        let url = APIBaseURLResolver.resolve(envValue: "https://api.example.com", infoPlistValue: "https://plist.example.com")
        #expect(url.absoluteString == "https://api.example.com")
    }

    @Test func infoPlistUsedWhenNoEnv() {
        let url = APIBaseURLResolver.resolve(envValue: nil, infoPlistValue: "https://obli.supabase.co")
        #expect(url.absoluteString == "https://obli.supabase.co")
    }

    @Test func unexpandedBuildSettingIsIgnored() {
        // If the per-config build setting is missing, the plist ships the literal.
        let url = APIBaseURLResolver.resolve(envValue: nil, infoPlistValue: "$(OBLI_API_BASE_URL)")
        #expect(url == APIBaseURLResolver.fallback)
    }

    @Test func emptyValuesFallBackToLocalhost() {
        #expect(APIBaseURLResolver.resolve(envValue: nil, infoPlistValue: nil) == APIBaseURLResolver.fallback)
        #expect(APIBaseURLResolver.resolve(envValue: nil, infoPlistValue: "") == APIBaseURLResolver.fallback)
        #expect(APIBaseURLResolver.fallback.absoluteString == "http://127.0.0.1:8787")
    }
}
