import Foundation

struct BackendAuthService: AuthService {
    private let baseURL: URL
    private let urlSession: URLSession
    private let tokenStore: AuthTokenStore
    private let jsonEncoder: JSONEncoder
    private let jsonDecoder: JSONDecoder

    init(
        baseURL: URL,
        tokenStore: AuthTokenStore,
        urlSession: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.tokenStore = tokenStore
        self.urlSession = urlSession
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.jsonEncoder = encoder
        self.jsonDecoder = JSONDecoder()
    }

    func startProcoreOAuth() async throws -> ProcoreOAuthStart {
        let request = try jsonRequest(path: "/api/procore/oauth/start", body: EmptyRequestBody())
        let response: BackendOAuthStartResponse = try await decodedResponse(for: request)
        guard let authorizationURL = response.authorizationURL else {
            throw BackendAuthError.missingAuthorizationURL
        }
        return ProcoreOAuthStart(authorizationURL: authorizationURL, state: response.state)
    }

    func completeProcoreOAuth(callbackURL: URL) async throws -> AuthSession {
        if let errorCode = Self.queryValue("error", in: callbackURL) {
            throw BackendAuthError.oauthCallbackFailed(errorCode)
        }

        // Backend-driven flow: the callback bounced back to obli:// carrying a
        // minted session token (the backend already holds the Procore token).
        if let sessionToken = Self.queryValue("sessionToken", in: callbackURL) {
            try await tokenStore.save(StoredAuthToken(value: sessionToken, expiresAt: nil))
            var request = URLRequest(url: url(for: "/api/auth/session"))
            request.httpMethod = "GET"
            applyAuthorization(sessionToken, to: &request)
            let response: BackendAuthSessionResponse = try await decodedResponse(for: request)
            if let refreshedToken = response.storedToken {
                try await tokenStore.save(refreshedToken)
            }
            return try response.domainValue(requiresToken: false)
        }

        let body = OAuthCompleteRequestBody(callbackURL: callbackURL.absoluteString)
        let request = try jsonRequest(path: "/api/procore/oauth/complete", body: body)
        let response: BackendAuthSessionResponse = try await decodedResponse(for: request)
        let session = try response.domainValue(requiresToken: true)
        let token = try response.requiredStoredToken()
        try await tokenStore.save(token)
        return session
    }

    private static func queryValue(_ name: String, in url: URL) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first { $0.name == name }?
            .value
    }

    func restoreSession() async throws -> AuthSession? {
        guard let token = try await tokenStore.load() else {
            return nil
        }
        if token.isExpired() {
            return try await refreshSessionIfNeeded()
        }

        var request = URLRequest(url: url(for: "/api/auth/session"))
        request.httpMethod = "GET"
        applyAuthorization(token.value, to: &request)
        do {
            let response: BackendAuthSessionResponse = try await decodedResponse(for: request)
            if let refreshedToken = response.storedToken {
                try await tokenStore.save(refreshedToken)
            }
            return try response.domainValue(requiresToken: false)
        } catch BackendAPIError.httpStatus(401, _) {
            try await tokenStore.clear()
            return nil
        } catch BackendAPIError.httpStatus(403, _) {
            try await tokenStore.clear()
            return nil
        }
    }

    func refreshSessionIfNeeded() async throws -> AuthSession? {
        guard let token = try await tokenStore.load() else {
            return nil
        }
        guard token.isExpired() else {
            return try await restoreSession()
        }

        var request = try jsonRequest(path: "/api/auth/refresh", body: EmptyRequestBody())
        applyAuthorization(token.value, to: &request)
        do {
            let response: BackendAuthSessionResponse = try await decodedResponse(for: request)
            let refreshedToken = try response.requiredStoredToken()
            try await tokenStore.save(refreshedToken)
            return try response.domainValue(requiresToken: true)
        } catch BackendAPIError.httpStatus(401, _) {
            try await tokenStore.clear()
            return nil
        } catch BackendAPIError.httpStatus(403, _) {
            try await tokenStore.clear()
            return nil
        }
    }

    func signOut() async {
        if let token = try? await tokenStore.load() {
            if var request = try? jsonRequest(path: "/api/auth/signout", body: EmptyRequestBody()) {
                applyAuthorization(token.value, to: &request)
                _ = try? await emptyResponse(for: request)
            }
        }
        try? await tokenStore.clear()
    }

    private func jsonRequest<RequestBody: Encodable>(path: String, body: RequestBody) throws -> URLRequest {
        var request = URLRequest(url: url(for: path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try jsonEncoder.encode(body)
        return request
    }

    private func decodedResponse<ResponseBody: Decodable>(for request: URLRequest) async throws -> ResponseBody {
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw BackendAPIError.httpStatus(httpResponse.statusCode, body)
        }

        do {
            return try jsonDecoder.decode(ResponseBody.self, from: data)
        } catch {
            throw BackendAPIError.decodingFailed(error.localizedDescription)
        }
    }

    private func emptyResponse(for request: URLRequest) async throws {
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw BackendAPIError.httpStatus(httpResponse.statusCode, body)
        }
    }

    private func url(for path: String) -> URL {
        baseURL.appendingPathComponent(path.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
    }

    private func applyAuthorization(_ token: String, to request: inout URLRequest) {
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }
}

enum BackendAuthError: LocalizedError {
    case missingAuthorizationURL
    case missingSessionToken
    case oauthCallbackFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingAuthorizationURL:
            "The backend did not return a Procore authorization URL."
        case .missingSessionToken:
            "The backend did not return an Obli session token."
        case .oauthCallbackFailed(let reason):
            "Procore sign-in failed: \(reason)"
        }
    }
}

private struct EmptyRequestBody: Encodable {}

private struct OAuthCompleteRequestBody: Encodable {
    let callbackURL: String
}

private struct BackendOAuthStartResponse: Decodable {
    let authorizationURL: URL?
    let state: String?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        let urlString = container.string(for: "authorizationURL")
            ?? container.string(for: "authorizationUrl")
            ?? container.string(for: "authorization_url")
            ?? container.string(for: "url")
            ?? dataContainer?.string(for: "authorizationURL")
            ?? dataContainer?.string(for: "authorizationUrl")
            ?? dataContainer?.string(for: "authorization_url")
            ?? dataContainer?.string(for: "url")
        authorizationURL = urlString.flatMap(URL.init(string:))
        state = container.string(for: "state") ?? dataContainer?.string(for: "state")
    }
}

private struct BackendAuthSessionResponse: Decodable {
    let user: SignedInUser
    let tokenValue: String?
    let expiresAt: Date?
    let isProcoreConnected: Bool

    var storedToken: StoredAuthToken? {
        tokenValue.map { StoredAuthToken(value: $0, expiresAt: expiresAt) }
    }

    func requiredStoredToken() throws -> StoredAuthToken {
        guard let storedToken else {
            throw BackendAuthError.missingSessionToken
        }
        return storedToken
    }

    func domainValue(requiresToken: Bool) throws -> AuthSession {
        if requiresToken {
            _ = try requiredStoredToken()
        }
        return AuthSession(user: user, expiresAt: expiresAt, isProcoreConnected: isProcoreConnected)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyCodingKey.self)
        let dataContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "data")
        let sessionContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "session")
        let dataSessionContainer = try? dataContainer?.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "session")
        let userContainer = try? container.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "user")
        let dataUserContainer = try? dataContainer?.nestedContainer(keyedBy: AnyCodingKey.self, forKey: "user")

        tokenValue = Self.firstString(
            in: [container, sessionContainer, dataContainer, dataSessionContainer],
            keys: ["sessionToken", "session_token", "token", "accessToken"]
        )

        expiresAt = container.date(for: "expiresAt")
            ?? container.date(for: "expires_at")
            ?? sessionContainer?.date(for: "expiresAt")
            ?? sessionContainer?.date(for: "expires_at")
            ?? dataContainer?.date(for: "expiresAt")
            ?? dataContainer?.date(for: "expires_at")
            ?? dataSessionContainer?.date(for: "expiresAt")
            ?? dataSessionContainer?.date(for: "expires_at")

        isProcoreConnected = container.bool(for: "isProcoreConnected")
            ?? container.bool(for: "procoreConnected")
            ?? sessionContainer?.bool(for: "isProcoreConnected")
            ?? sessionContainer?.bool(for: "procoreConnected")
            ?? dataContainer?.bool(for: "isProcoreConnected")
            ?? dataContainer?.bool(for: "procoreConnected")
            ?? dataSessionContainer?.bool(for: "isProcoreConnected")
            ?? dataSessionContainer?.bool(for: "procoreConnected")
            ?? true

        let userContainers = [userContainer, dataUserContainer, container, dataContainer]
        let displayName = Self.firstString(in: userContainers, keys: ["displayName", "name"]) ?? "Procore user"
        let email = Self.firstString(in: userContainers, keys: ["email"]) ?? "unknown@procore.local"
        let procoreUserID = Self.firstString(in: userContainers, keys: ["procoreUserID", "procoreUserId", "id"])
        let procoreCompanyID = Self.firstString(in: userContainers, keys: [
            "procoreCompanyID",
            "procoreCompanyId",
            "companyID",
            "companyId",
        ])

        user = SignedInUser(
            displayName: displayName,
            email: email,
            procoreUserID: procoreUserID,
            procoreCompanyID: procoreCompanyID
        )
    }

    private static func firstString(
        in containers: [KeyedDecodingContainer<AnyCodingKey>?],
        keys: [String]
    ) -> String? {
        for container in containers {
            guard let container else { continue }
            for key in keys {
                if let value = container.string(for: key) {
                    return value
                }
            }
        }
        return nil
    }
}

private struct AnyCodingKey: CodingKey, ExpressibleByStringLiteral {
    let stringValue: String
    let intValue: Int?

    init(stringLiteral value: String) {
        self.stringValue = value
        self.intValue = nil
    }

    init(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }

    init(intValue: Int) {
        self.stringValue = String(intValue)
        self.intValue = intValue
    }
}

private extension KeyedDecodingContainer where K == AnyCodingKey {
    func string(for key: String) -> String? {
        if let value = try? decodeIfPresent(String.self, forKey: AnyCodingKey(stringValue: key)) {
            return value
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: AnyCodingKey(stringValue: key)) {
            return String(intValue)
        }
        return nil
    }

    func bool(for key: String) -> Bool? {
        if let value = try? decodeIfPresent(Bool.self, forKey: AnyCodingKey(stringValue: key)) {
            return value
        }
        if let stringValue = string(for: key)?.lowercased() {
            return ["true", "yes", "1"].contains(stringValue)
        }
        return nil
    }

    func date(for key: String) -> Date? {
        guard let stringValue = string(for: key) else {
            return nil
        }
        if let date = ISO8601DateFormatter().date(from: stringValue) {
            return date
        }
        if let interval = TimeInterval(stringValue) {
            return Date(timeIntervalSince1970: interval)
        }
        return nil
    }
}
