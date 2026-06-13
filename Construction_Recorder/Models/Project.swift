import Foundation
import SwiftData

@Model
final class Project: Identifiable {
    @Attribute(.unique) var localID: UUID
    var procoreProjectID: String?
    var procoreCompanyID: String?
    var name: String
    var code: String
    var address: String
    var role: String
    var phase: String
    var defaultRFIManager: String
    var defaultRFIManagerProcoreID: String?
    var defaultAssignees: String = ""
    var defaultAssigneeProcoreIDs: [String] = []
    var savedLocations: [String] = []
    var defaultLocation: String = ""
    var defaultResponsibleContractor: String = ""
    var defaultSpecification: String = ""
    /// Optional RFI number prefix (e.g. "RFI-"); Procore auto-numbers and returns full_number.
    var rfiNumberPrefix: String = ""
    var lastSyncAt: Date?
    var createdAt: Date
    var updatedAt: Date

    var voiceNotes: [VoiceNote]

    var rfis: [RFI]

    var id: UUID { localID }

    var isProcoreDestinationReady: Bool {
        !(procoreProjectID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !(procoreCompanyID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(
        localID: UUID = UUID(),
        procoreProjectID: String? = nil,
        procoreCompanyID: String? = nil,
        name: String,
        code: String,
        address: String,
        role: String,
        phase: String,
        defaultRFIManager: String,
        defaultRFIManagerProcoreID: String? = nil,
        defaultAssignees: String = "",
        defaultAssigneeProcoreIDs: [String] = [],
        savedLocations: [String] = [],
        defaultLocation: String = "",
        defaultResponsibleContractor: String = "",
        defaultSpecification: String = "",
        rfiNumberPrefix: String = "",
        lastSyncAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        voiceNotes: [VoiceNote] = [],
        rfis: [RFI] = []
    ) {
        self.localID = localID
        self.procoreProjectID = procoreProjectID
        self.procoreCompanyID = procoreCompanyID
        self.name = name
        self.code = code
        self.address = address
        self.role = role
        self.phase = phase
        self.defaultRFIManager = defaultRFIManager
        self.defaultRFIManagerProcoreID = defaultRFIManagerProcoreID
        self.defaultAssignees = defaultAssignees
        self.defaultAssigneeProcoreIDs = defaultAssigneeProcoreIDs
        self.savedLocations = savedLocations
        self.defaultLocation = defaultLocation
        self.defaultResponsibleContractor = defaultResponsibleContractor
        self.defaultSpecification = defaultSpecification
        self.rfiNumberPrefix = rfiNumberPrefix
        self.lastSyncAt = lastSyncAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.voiceNotes = voiceNotes
        self.rfis = rfis
    }
}
