import Foundation
import SwiftData

/// One entry in an RFI's Procore conversation — the original question or a reply.
struct RFIThreadEntry: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var author: String
    var body: String
    var createdAt: Date?
    var isQuestion: Bool
}

@Model
final class RFI: Identifiable {
    @Attribute(.unique) var localID: UUID
    var idempotencyKey: String
    var procoreID: String?
    var procoreNumber: String?
    var kindRawValue: String
    var subject: String
    var question: String
    var statusRawValue: String
    var dueDate: Date?
    var rfiManager: String
    var rfiManagerProcoreID: String?
    var assignees: String
    var assigneeProcoreIDsRawValue: String
    var responsibleContractor: String
    var specification: String
    var drawing: String
    var location: String
    var costCode: String
    var costImpact: String
    var scheduleImpact: String
    var ballInCourt: String
    var aiContextSummary: String
    var aiContextSource: String
    var aiContextRelatedRecordID: String?
    var aiContextAccepted: Bool
    var loggedNote: String
    var responseText: String
    var responseAuthor: String
    var thread: [RFIThreadEntry] = []
    var createdAt: Date
    var updatedAt: Date
    var submittedAt: Date?
    var respondedAt: Date?

    var project: Project?

    var fields: [RFIField]

    var attachments: [Attachment]

    var id: UUID { localID }

    var kind: RFIKind {
        get { RFIKind(rawValue: kindRawValue) ?? .question }
        set { kindRawValue = newValue.rawValue }
    }

    var status: RFIStatus {
        get { RFIStatus(rawValue: statusRawValue) ?? .draft }
        set { statusRawValue = newValue.rawValue }
    }

    var assigneeProcoreIDs: [String] {
        get {
            assigneeProcoreIDsRawValue
                .split(separator: ",")
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        set {
            assigneeProcoreIDsRawValue = newValue
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: ",")
        }
    }

    var isReadyForSubmit: Bool {
        validationResult.isReadyForSubmit
    }

    var isProcoreDestinationReady: Bool {
        project?.isProcoreDestinationReady == true
    }

    var isReadyForProcoreSubmit: Bool {
        isReadyForSubmit && isProcoreDestinationReady
    }

    var procoreDestinationMissingSummary: String {
        guard let project else { return "Project not set" }

        var missing: [String] = []
        if (project.procoreCompanyID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append("company ID")
        }
        if (project.procoreProjectID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append("project ID")
        }
        return missing.isEmpty ? "" : "Missing Procore \(missing.joined(separator: " and "))"
    }

    var validationResult: RFIValidationResult {
        RFIValidator.validateForSubmit(
            subject: subject,
            question: question,
            dueDate: dueDate,
            rfiManager: rfiManager,
            assignees: assignees
        )
    }

    init(
        localID: UUID = UUID(),
        idempotencyKey: String = UUID().uuidString,
        procoreID: String? = nil,
        procoreNumber: String? = nil,
        kind: RFIKind = .question,
        subject: String,
        question: String,
        status: RFIStatus,
        dueDate: Date? = nil,
        rfiManager: String = "",
        rfiManagerProcoreID: String? = nil,
        assignees: String = "",
        assigneeProcoreIDs: [String] = [],
        responsibleContractor: String = "",
        specification: String = "",
        drawing: String = "",
        location: String = "",
        costCode: String = "",
        costImpact: String = "",
        scheduleImpact: String = "",
        ballInCourt: String = "",
        aiContextSummary: String = "",
        aiContextSource: String = "",
        aiContextRelatedRecordID: String? = nil,
        aiContextAccepted: Bool = false,
        loggedNote: String = "",
        responseText: String = "",
        responseAuthor: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        submittedAt: Date? = nil,
        respondedAt: Date? = nil,
        project: Project? = nil,
        fields: [RFIField] = [],
        attachments: [Attachment] = []
    ) {
        self.localID = localID
        self.idempotencyKey = idempotencyKey
        self.procoreID = procoreID
        self.procoreNumber = procoreNumber
        self.kindRawValue = kind.rawValue
        self.subject = subject
        self.question = question
        self.statusRawValue = status.rawValue
        self.dueDate = dueDate
        self.rfiManager = rfiManager
        self.rfiManagerProcoreID = rfiManagerProcoreID
        self.assignees = assignees
        self.assigneeProcoreIDsRawValue = assigneeProcoreIDs
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ",")
        self.responsibleContractor = responsibleContractor
        self.specification = specification
        self.drawing = drawing
        self.location = location
        self.costCode = costCode
        self.costImpact = costImpact
        self.scheduleImpact = scheduleImpact
        self.ballInCourt = ballInCourt
        self.aiContextSummary = aiContextSummary
        self.aiContextSource = aiContextSource
        self.aiContextRelatedRecordID = aiContextRelatedRecordID
        self.aiContextAccepted = aiContextAccepted
        self.loggedNote = loggedNote
        self.responseText = responseText
        self.responseAuthor = responseAuthor
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.submittedAt = submittedAt
        self.respondedAt = respondedAt
        self.project = project
        self.fields = fields
        self.attachments = attachments
    }
}
