import Foundation
import SwiftData

@Model
final class RFIField: Identifiable {
    @Attribute(.unique) var localID: UUID
    var key: String
    var label: String
    var value: String
    var sourceRawValue: String
    var confidence: Double
    var isRequired: Bool
    var editedByUser: Bool
    var createdAt: Date
    var updatedAt: Date

    var rfi: RFI?

    var id: UUID { localID }

    var source: RFIFieldSource {
        get { RFIFieldSource(rawValue: sourceRawValue) ?? .obli }
        set { sourceRawValue = newValue.rawValue }
    }

    init(
        localID: UUID = UUID(),
        key: String,
        label: String,
        value: String,
        source: RFIFieldSource,
        confidence: Double = 1,
        isRequired: Bool,
        editedByUser: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        rfi: RFI? = nil
    ) {
        self.localID = localID
        self.key = key
        self.label = label
        self.value = value
        self.sourceRawValue = source.rawValue
        self.confidence = confidence
        self.isRequired = isRequired
        self.editedByUser = editedByUser
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.rfi = rfi
    }
}
