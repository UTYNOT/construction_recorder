import Foundation
import Testing
@testable import Construction_Recorder

@Suite(.serialized)
struct BackendAuthServiceTests {
    @Test func startsOAuthAndDecodesAuthorizationURL() async throws {
        let tokenStore = InMemoryAuthTokenStore()
        let service = makeService(tokenStore: tokenStore) { request in
            #expect(request.url?.path == "/api/procore/oauth/start")
            #expect(request.httpMethod == "POST")

            return jsonResponse(#"{"data":{"authorization_url":"https://login.procore.com/oauth/authorize?state=abc","state":"abc"}}"#)
        }

        let start = try await service.startProcoreOAuth()

        #expect(start.authorizationURL.absoluteString.contains("login.procore.com/oauth/authorize"))
        #expect(start.state == "abc")
    }

    @Test func completesOAuthStoresBackendSessionAndMapsUser() async throws {
        let tokenStore = InMemoryAuthTokenStore()
        let service = makeService(tokenStore: tokenStore) { request in
            #expect(request.url?.path == "/api/procore/oauth/complete")
            #expect(request.httpMethod == "POST")
            // JSONEncoder escapes forward slashes as "\/", so normalize before matching.
            let body = String(data: request.httpBodyStreamData, encoding: .utf8)?
                .replacingOccurrences(of: "\\/", with: "/")
            #expect(body?.contains("obli://auth/procore/callback") == true)

            return jsonResponse("""
            {
              "data": {
                "session": {
                  "token": "obli-session-123",
                  "expires_at": "2026-06-12T12:30:00Z",
                  "procoreConnected": true
                },
                "user": {
                  "name": "Sam Carter",
                  "email": "sam.carter@example.com",
                  "procoreUserId": "U-204",
                  "companyId": "C-117"
                }
              }
            }
            """)
        }

        let session = try await service.completeProcoreOAuth(
            callbackURL: URL(string: "obli://auth/procore/callback?code=abc")!
        )
        let storedToken = await tokenStore.storedToken

        #expect(session.user.displayName == "Sam Carter")
        #expect(session.user.email == "sam.carter@example.com")
        #expect(session.user.procoreUserID == "U-204")
        #expect(session.user.procoreCompanyID == "C-117")
        #expect(session.isProcoreConnected)
        #expect(storedToken?.value == "obli-session-123")
        #expect(storedToken?.expiresAt != nil)
    }

    @Test func restoresSessionWithBearerToken() async throws {
        let tokenStore = InMemoryAuthTokenStore(
            initialToken: StoredAuthToken(
                value: "existing-session",
                expiresAt: Date().addingTimeInterval(60 * 60)
            )
        )
        let service = makeService(tokenStore: tokenStore) { request in
            #expect(request.url?.path == "/api/auth/session")
            #expect(request.httpMethod == "GET")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer existing-session")

            return jsonResponse("""
            {
              "session": {"procoreConnected": true},
              "user": {
                "displayName": "Nora Kim",
                "email": "nora.kim@example.com",
                "procoreUserID": "U-900"
              }
            }
            """)
        }

        let session = try await service.restoreSession()

        #expect(session?.user.displayName == "Nora Kim")
        #expect(session?.user.email == "nora.kim@example.com")
        #expect(session?.isProcoreConnected == true)
    }

    @Test func expiredSessionRefreshesAndStoresNewToken() async throws {
        let tokenStore = InMemoryAuthTokenStore(
            initialToken: StoredAuthToken(
                value: "expired-session",
                expiresAt: Date().addingTimeInterval(-60)
            )
        )
        let service = makeService(tokenStore: tokenStore) { request in
            #expect(request.url?.path == "/api/auth/refresh")
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer expired-session")

            return jsonResponse("""
            {
              "session": {
                "token": "fresh-session",
                "expiresAt": "2026-06-12T13:00:00Z",
                "isProcoreConnected": true
              },
              "user": {
                "name": "Sam Carter",
                "email": "sam.carter@example.com"
              }
            }
            """)
        }

        let session = try await service.restoreSession()
        let storedToken = await tokenStore.storedToken

        #expect(session?.user.displayName == "Sam Carter")
        #expect(storedToken?.value == "fresh-session")
    }

    @Test func apiClientAddsStoredSessionBearerToken() async throws {
        let tokenStore = InMemoryAuthTokenStore(
            initialToken: StoredAuthToken(
                value: "api-session",
                expiresAt: Date().addingTimeInterval(60 * 60)
            )
        )
        MockURLProtocol.handler = { request in
            #expect(request.url?.path == "/api/procore/projects")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer api-session")

            return jsonResponse(#"{"projects":[{"id":"P-2184","companyID":"C-117","name":"Mercer Tower","code":"MER-L2"}]}"#)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        let service = BackendAPIService(
            baseURL: URL(string: "http://127.0.0.1:8791")!,
            urlSession: URLSession(configuration: configuration),
            tokenStore: tokenStore
        )

        let projects = try await service.fetchProjects()

        #expect(projects.first?.id == "P-2184")
    }

    private func makeService(
        tokenStore: InMemoryAuthTokenStore,
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> BackendAuthService {
        MockURLProtocol.handler = handler
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return BackendAuthService(
            baseURL: URL(string: "http://127.0.0.1:8791")!,
            tokenStore: tokenStore,
            urlSession: URLSession(configuration: configuration)
        )
    }
}

private actor InMemoryAuthTokenStore: AuthTokenStore {
    private(set) var storedToken: StoredAuthToken?

    init(initialToken: StoredAuthToken? = nil) {
        self.storedToken = initialToken
    }

    func save(_ token: StoredAuthToken) async throws {
        storedToken = token
    }

    func load() async throws -> StoredAuthToken? {
        storedToken
    }

    func clear() async throws {
        storedToken = nil
    }
}

private final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: BackendAPIError.invalidResponse)
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

nonisolated private func jsonResponse(_ json: String, statusCode: Int = 200) -> (HTTPURLResponse, Data) {
    (
        HTTPURLResponse(
            url: URL(string: "http://127.0.0.1:8791")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!,
        Data(json.utf8)
    )
}

private extension URLRequest {
    var httpBodyStreamData: Data {
        if let httpBody {
            return httpBody
        }
        guard let httpBodyStream else {
            return Data()
        }
        httpBodyStream.open()
        defer { httpBodyStream.close() }

        var data = Data()
        let bufferSize = 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while httpBodyStream.hasBytesAvailable {
            let count = httpBodyStream.read(buffer, maxLength: bufferSize)
            if count <= 0 {
                break
            }
            data.append(buffer, count: count)
        }
        return data
    }
}
