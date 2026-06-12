import Foundation
import SwiftData

@Model
final class SyncJob: Identifiable {
    @Attribute(.unique) var localID: UUID
    var operationRawValue: String
    var entityLocalID: UUID
    var idempotencyKey: String
    var payloadSummary: String
    var retryCount: Int
    var lastError: String?
    var nextRetryAt: Date?
    var stateRawValue: String
    var createdAt: Date
    var updatedAt: Date

    var id: UUID { localID }

    var operation: SyncOperation {
        get { SyncOperation(rawValue: operationRawValue) ?? .createRFI }
        set { operationRawValue = newValue.rawValue }
    }

    var state: SyncJobState {
        get { SyncJobState(rawValue: stateRawValue) ?? .queued }
        set { stateRawValue = newValue.rawValue }
    }

    init(
        localID: UUID = UUID(),
        operation: SyncOperation,
        entityLocalID: UUID,
        idempotencyKey: String = UUID().uuidString,
        payloadSummary: String,
        retryCount: Int = 0,
        lastError: String? = nil,
        nextRetryAt: Date? = nil,
        state: SyncJobState = .queued,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.localID = localID
        self.operationRawValue = operation.rawValue
        self.entityLocalID = entityLocalID
        self.idempotencyKey = idempotencyKey
        self.payloadSummary = payloadSummary
        self.retryCount = retryCount
        self.lastError = lastError
        self.nextRetryAt = nextRetryAt
        self.stateRawValue = state.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
