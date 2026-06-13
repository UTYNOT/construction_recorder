import Foundation
import SwiftData

enum SeedData {
    /// Seed company/project ID prefix used by demo data, distinct from real
    /// numeric Procore IDs (e.g. company 4284741). Used to purge seed projects
    /// once the app runs against real Procore.
    static let seedCompanyID = "C-117"

    static func ensureSeeded(in context: ModelContext, existingProjectCount: Int, includeDemoRecords: Bool = true, seedProject: Bool = true) {
        guard seedProject else { return }
        guard existingProjectCount == 0 else { return }

        let project = Project(
            procoreProjectID: "P-2184",
            procoreCompanyID: "C-117",
            name: "Mercer Tower",
            code: "MER-L2",
            address: "120 Mercer Street",
            role: "Superintendent",
            phase: "Level 2 structure",
            defaultRFIManager: "Nora Kim",
            lastSyncAt: Calendar.current.date(byAdding: .minute, value: -2, to: Date())
        )

        guard includeDemoRecords else {
            context.insert(project)
            try? context.save()
            return
        }

        let openRFI = RFI(
            procoreID: "928812",
            procoreNumber: "RFI-0428",
            subject: "Rebar conflict at north stair landing",
            question: "Please confirm whether the north stair landing rebar should be adjusted around the embed plate at grid C4 / L2, or whether the embed plate location should be revised before the pour.",
            status: .awaitingResponse,
            dueDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss",
            responsibleContractor: "Northline Concrete",
            specification: "03 30 00",
            drawing: "S-204 Rev 3",
            location: "Grid C4 / L2",
            costCode: "03-300",
            costImpact: "Unknown",
            scheduleImpact: "Potential pour delay",
            ballInCourt: "Elena Voss",
            submittedAt: Calendar.current.date(byAdding: .hour, value: -4, to: Date()),
            project: project
        )

        let draftRFI = RFI(
            subject: "Sleeve missing at east corridor wall",
            question: "Confirm whether the electrical sleeve should be core-drilled after layout or if the wall should be reopened before inspection.",
            status: .draft,
            dueDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()),
            rfiManager: "",
            assignees: "Marco Silva",
            responsibleContractor: "Apex Electrical",
            specification: "26 05 33",
            drawing: "E-112 Rev 2",
            location: "East corridor / Grid F6",
            scheduleImpact: "No known impact",
            project: project
        )

        let note = VoiceNote(
            createdBy: "Sam Carter",
            durationSeconds: 37,
            localAudioPath: "Application Support/VoiceNotes/rebar-conflict-c4.m4a",
            transcript: "North stair landing, grid C4, level two. Rebar is clashing with the embed plate before the pour. Need engineer direction before closeout.",
            state: .savedLocally,
            associatedRFILocalID: openRFI.localID,
            project: project
        )

        let segment = VoiceSegment(
            segmentIndex: 1,
            durationSeconds: 37,
            localAudioPath: note.localAudioPath,
            transcript: note.transcript,
            voiceNote: note
        )

        let attachment = Attachment(
            localFilePath: "Application Support/Attachments/grid-c4-photo.jpg",
            mimeType: "image/jpeg",
            uploadState: .uploaded,
            procoreAttachmentID: "ATT-774",
            projectName: project.name,
            uploadedBy: "Sam Carter",
            rfi: openRFI,
            voiceNote: note
        )

        let fields = [
            RFIField(key: "subject", label: "Subject", value: openRFI.subject, source: .fromNote, confidence: 0.93, isRequired: true, rfi: openRFI),
            RFIField(key: "question", label: "Question", value: openRFI.question, source: .obli, confidence: 0.86, isRequired: true, rfi: openRFI),
            RFIField(key: "dueDate", label: "Due date", value: "3 days", source: .procore, confidence: 1, isRequired: true, rfi: openRFI),
            RFIField(key: "rfiManager", label: "RFI manager", value: openRFI.rfiManager, source: .procore, confidence: 1, isRequired: true, rfi: openRFI),
            RFIField(key: "location", label: "Location", value: openRFI.location, source: .fromNote, confidence: 0.91, isRequired: false, rfi: openRFI),
            RFIField(key: "specification", label: "Specification", value: openRFI.specification, source: .obli, confidence: 0.72, isRequired: false, rfi: openRFI),
        ]

        let syncJob = SyncJob(
            operation: .fetchStatus,
            entityLocalID: openRFI.localID,
            idempotencyKey: openRFI.idempotencyKey,
            payloadSummary: "Fetch status for RFI-0428",
            state: .queued
        )

        context.insert(project)
        context.insert(openRFI)
        context.insert(draftRFI)
        context.insert(note)
        context.insert(segment)
        context.insert(attachment)
        fields.forEach(context.insert)
        context.insert(syncJob)

        project.rfis = [openRFI, draftRFI]
        project.voiceNotes = [note]
        openRFI.fields = fields
        openRFI.attachments = [attachment]
        note.segments = [segment]
        note.attachments = [attachment]

        try? context.save()
    }

    static func removeDemoRecordsIfNeeded(in context: ModelContext, backendModeEnabled: Bool, removeSeedProjects: Bool = false) {
        guard backendModeEnabled else { return }

        // In Procore mode, purge any leftover seed projects (and their cascade)
        // so the picker shows only real Procore projects.
        if removeSeedProjects, let projects = try? context.fetch(FetchDescriptor<Project>()) {
            for project in projects where project.procoreCompanyID == seedCompanyID {
                context.delete(project)
            }
        }

        removeRecords(
            RFI.self,
            in: context,
            matching: [
                "Rebar conflict at north stair landing",
                "Sleeve missing at east corridor wall",
            ],
            value: \.subject
        )
        removeRecords(
            VoiceNote.self,
            in: context,
            matching: [
                "North stair landing, grid C4, level two. Rebar is clashing with the embed plate before the pour. Need engineer direction before closeout.",
            ],
            value: \.transcript
        )
        removeRecords(
            VoiceSegment.self,
            in: context,
            matching: [
                "Application Support/VoiceNotes/rebar-conflict-c4.m4a",
            ],
            optionalValue: \.localAudioPath
        )
        removeRecords(
            Attachment.self,
            in: context,
            matching: [
                "Application Support/Attachments/grid-c4-photo.jpg",
            ],
            value: \.localFilePath
        )

        try? context.save()
    }

    private static func removeRecords<Model: PersistentModel>(
        _ model: Model.Type,
        in context: ModelContext,
        matching seededValues: Set<String>,
        value: KeyPath<Model, String>
    ) {
        guard let records = try? context.fetch(FetchDescriptor<Model>()) else { return }

        for record in records where seededValues.contains(record[keyPath: value]) {
            context.delete(record)
        }
    }

    private static func removeRecords<Model: PersistentModel>(
        _ model: Model.Type,
        in context: ModelContext,
        matching seededValues: Set<String>,
        optionalValue: KeyPath<Model, String?>
    ) {
        guard let records = try? context.fetch(FetchDescriptor<Model>()) else { return }

        for record in records where record[keyPath: optionalValue].map(seededValues.contains) == true {
            context.delete(record)
        }
    }
}
