import Foundation
import SwiftData

/// A file the office attached to a question or reply (PDF, screenshot, etc.).
/// Carries id/filename/type only — the bytes are streamed on demand through the
/// backend proxy (`/api/procore/rfis/{id}/attachments/{aid}`) so the Procore
/// token never reaches the device.
struct RFIResponseAttachment: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var filename: String
    var contentType: String
    /// Procore's `can_be_viewed`. API-uploaded files often stay false (still
    /// processing / not retrievable) — the UI shows that instead of hanging.
    var viewable: Bool

    init(id: String, filename: String, contentType: String, viewable: Bool = true) {
        self.id = id
        self.filename = filename
        self.contentType = contentType
        self.viewable = viewable
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        filename = try c.decode(String.self, forKey: .filename)
        contentType = try c.decode(String.self, forKey: .contentType)
        viewable = try c.decodeIfPresent(Bool.self, forKey: .viewable) ?? true
    }

    var isPDF: Bool { contentType.contains("pdf") || filename.lowercased().hasSuffix(".pdf") }
    var isImage: Bool { contentType.hasPrefix("image/") }

    /// A human label for the chip. Procore returns a prostore storage key (e.g.
    /// "1474824-c/235033-p/63ac…") as the filename for API-uploaded files, which
    /// is meaningless to the user — fall back to a type-based name in that case.
    var displayName: String {
        let looksLikeStorageKey = filename.contains("/") || (!filename.contains(".") && filename.count > 24)
        if !looksLikeStorageKey, !filename.isEmpty { return filename }
        if isPDF { return "PDF document" }
        if isImage { return "Photo" }
        return "Attachment"
    }
}

/// One entry in an RFI's Procore conversation — the original question or a reply.
struct RFIThreadEntry: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var author: String
    var body: String
    var createdAt: Date?
    var isQuestion: Bool
    var attachments: [RFIResponseAttachment]

    init(id: String, author: String, body: String, createdAt: Date?, isQuestion: Bool, attachments: [RFIResponseAttachment] = []) {
        self.id = id
        self.author = author
        self.body = body
        self.createdAt = createdAt
        self.isQuestion = isQuestion
        self.attachments = attachments
    }

    // Tolerant decode: threads persisted before attachments existed have no key.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        author = try c.decode(String.self, forKey: .author)
        body = try c.decode(String.self, forKey: .body)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt)
        isQuestion = try c.decode(Bool.self, forKey: .isQuestion)
        attachments = try c.decodeIfPresent([RFIResponseAttachment].self, forKey: .attachments) ?? []
    }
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
    // Procore parity fields (defaults keep existing stores migrating cleanly).
    var isPrivate: Bool = false
    var reference: String = ""
    var rfiStage: String = ""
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

    // Explicit inverse so an attachment added to a voice note reliably shows up on
    // the RFI derived from it (the same file is evidence on both). Without this,
    // SwiftData left rfi.attachments empty on the Edit-RFI screen.
    @Relationship(inverse: \Attachment.rfi)
    var attachments: [Attachment]

    var id: UUID { localID }

    /// The RFI number as the field user wants to read it: the project's prefix
    /// (e.g. "RFI-") + the Procore number, zero-padded when numeric ("RFI-009").
    /// Procore controls its own numbering, so the prefix is applied for display.
    var displayNumber: String? {
        guard let procoreNumber, !procoreNumber.isEmpty else { return nil }
        let prefix = project?.rfiNumberPrefix ?? ""
        if let n = Int(procoreNumber) { return prefix + String(format: "%03d", n) }
        return prefix + procoreNumber
    }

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
        isPrivate: Bool = false,
        reference: String = "",
        rfiStage: String = "",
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
        self.isPrivate = isPrivate
        self.reference = reference
        self.rfiStage = rfiStage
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
