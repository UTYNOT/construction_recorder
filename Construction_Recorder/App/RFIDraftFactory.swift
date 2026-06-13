import Foundation

/// Builds a draft `RFI` (and its `RFIField` rows) from extracted fields and
/// Procore directory defaults. Pure construction — no SwiftData insertion,
/// router, or app state — so it is unit-testable in isolation. The caller is
/// responsible for inserting the returned graph into the model context.
///
/// Critically, missing subject/question are left empty (never fabricated) so a
/// bogus RFI can't be filed; required fields with no value are marked `.required`.
enum RFIDraftFactory {
    /// The existing *draft* RFI a voice note is already linked to, if any. Used to
    /// guarantee one transcript maps to a single RFI draft: re-running review
    /// replaces this draft rather than creating a second one. Submitted RFIs
    /// (non-draft) are never returned, so they're never clobbered.
    static func linkedDraft(associatedRFILocalID: UUID?, in rfis: [RFI]) -> RFI? {
        guard let associatedRFILocalID else { return nil }
        return rfis.first { $0.localID == associatedRFILocalID && $0.status == .draft }
    }

    static func makeDraftRFI(
        from voiceNote: VoiceNote,
        project: Project,
        extractedFields: [ExtractedRFIField],
        directoryDefaults: ProcoreDirectoryDefaults = ProcoreDirectoryDefaults()
    ) -> RFI {
        func fieldValue(_ key: String, fallback: String = "") -> String {
            let value = extractedFields.first { $0.key == key }?.value ?? ""
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : value
        }

        func firstNonEmpty(_ values: String...) -> String {
            values.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
        }

        // Precedence for people/location/etc.: extracted value → the user's
        // per-project default → the live Procore directory default → empty.
        let rfiManager = fieldValue("rfiManager", fallback: firstNonEmpty(project.defaultRFIManager, directoryDefaults.rfiManager))
        let assignees = fieldValue("assignees", fallback: firstNonEmpty(project.defaultAssignees, directoryDefaults.assignees))

        let rfiManagerProcoreID: String? = {
            if rfiManager == project.defaultRFIManager, let id = project.defaultRFIManagerProcoreID, !id.isEmpty { return id }
            if rfiManager == directoryDefaults.rfiManager { return directoryDefaults.rfiManagerID }
            return nil
        }()
        let assigneeProcoreIDs: [String] = {
            if assignees == project.defaultAssignees, !project.defaultAssigneeProcoreIDs.isEmpty { return project.defaultAssigneeProcoreIDs }
            if assignees == directoryDefaults.assignees { return directoryDefaults.assigneeIDs }
            return []
        }()

        let rfi = RFI(
            subject: fieldValue("subject"),
            question: fieldValue("question"),
            status: .draft,
            dueDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            rfiManager: rfiManager,
            rfiManagerProcoreID: rfiManagerProcoreID,
            assignees: assignees,
            assigneeProcoreIDs: assigneeProcoreIDs,
            responsibleContractor: fieldValue("responsibleContractor", fallback: project.defaultResponsibleContractor),
            specification: fieldValue("specification", fallback: project.defaultSpecification),
            drawing: fieldValue("drawing"),
            location: fieldValue("location", fallback: project.defaultLocation),
            costImpact: fieldValue("costImpact"),
            scheduleImpact: fieldValue("scheduleImpact"),
            project: project
        )

        var fields = extractedFields.map { field in
            RFIField(
                key: field.key,
                label: field.label,
                value: field.value,
                source: field.source,
                confidence: field.confidence,
                isRequired: field.isRequired,
                rfi: rfi
            )
        }

        let representedKeys = Set(fields.map(\.key))
        let requiredFallbacks: [(String, String, String)] = [
            ("subject", "Subject", rfi.subject),
            ("question", "Question", rfi.question),
            ("dueDate", "Due date", "3 days"),
            ("rfiManager", "RFI manager", rfi.rfiManager),
            ("assignees", "Assignees", rfi.assignees),
        ]

        for fallback in requiredFallbacks where !representedKeys.contains(fallback.0) {
            fields.append(
                RFIField(
                    key: fallback.0,
                    label: fallback.1,
                    value: fallback.2,
                    source: requiredFallbackSource(for: fallback.0, value: fallback.2, directoryDefaults: directoryDefaults),
                    confidence: fallback.2.isEmpty ? 0 : 0.72,
                    isRequired: true,
                    rfi: rfi
                )
            )
        }

        rfi.fields = fields
        // Attachments are anchored to the voice note; assigning them to the RFI
        // (via the inverse relationship) makes the same files show as RFI evidence
        // without detaching them from the note. They survive a draft replacement
        // because the note keeps them even when the old draft RFI is deleted.
        rfi.attachments = voiceNote.attachments
        return rfi
    }

    static func requiredFallbackSource(
        for key: String,
        value: String,
        directoryDefaults: ProcoreDirectoryDefaults
    ) -> RFIFieldSource {
        guard !value.isEmpty else { return .required }
        if key == "rfiManager", value == directoryDefaults.rfiManager {
            return .procore
        }
        if key == "assignees", value == directoryDefaults.assignees {
            return .procore
        }
        return .obli
    }
}
