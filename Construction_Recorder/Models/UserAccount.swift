import Foundation
import SwiftData

@Model
final class UserAccount: Identifiable {
    @Attribute(.unique) var localID: UUID
    var authProvider: String
    var displayName: String
    var email: String
    var procoreUserID: String?
    var procoreCompanyID: String?
    var procoreConnectionState: String = "Disconnected"
    var sessionExpiresAt: Date?
    var lastAuthError: String?
    var createdAt: Date
    var updatedAt: Date

    var id: UUID { localID }

    init(
        localID: UUID = UUID(),
        authProvider: String,
        displayName: String,
        email: String,
        procoreUserID: String? = nil,
        procoreCompanyID: String? = nil,
        procoreConnectionState: String = "Disconnected",
        sessionExpiresAt: Date? = nil,
        lastAuthError: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.localID = localID
        self.authProvider = authProvider
        self.displayName = displayName
        self.email = email
        self.procoreUserID = procoreUserID
        self.procoreCompanyID = procoreCompanyID
        self.procoreConnectionState = procoreConnectionState
        self.sessionExpiresAt = sessionExpiresAt
        self.lastAuthError = lastAuthError
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
