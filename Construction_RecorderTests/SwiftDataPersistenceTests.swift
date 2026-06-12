import Foundation
import SwiftData
import Testing
@testable import Construction_Recorder

struct SwiftDataPersistenceTests {
    @Test func localDraftGraphPersistsInModelContainer() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)
        let project = Project(
            procoreProjectID: "P-2184",
            procoreCompanyID: "C-117",
            name: "Mercer Tower",
            code: "MER-L2",
            address: "117 Mercer Street",
            role: "Superintendent",
            phase: "Structure",
            defaultRFIManager: "Nora Kim"
        )
        let voiceNote = VoiceNote(
            createdBy: "Sam Carter",
            durationSeconds: 37,
            localAudioPath: "/tmp/voice-note.m4a",
            transcript: "North stair landing rebar conflicts with embed plate.",
            state: .savedLocally,
            project: project
        )
        let attachment = Construction_Recorder.Attachment(
            localFilePath: "/tmp/photo.jpg",
            mimeType: "image/jpeg",
            uploadState: .local,
            projectName: project.name,
            uploadedBy: "Sam Carter",
            voiceNote: voiceNote
        )
        let rfi = RFI(
            idempotencyKey: "persisted-rfi-key",
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            status: .readyToSync,
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss",
            project: project,
            attachments: [attachment]
        )
        let job = SyncJob(
            operation: .createRFI,
            entityLocalID: rfi.localID,
            idempotencyKey: rfi.idempotencyKey,
            payloadSummary: "Create \(rfi.subject)"
        )

        context.insert(project)
        context.insert(voiceNote)
        context.insert(attachment)
        context.insert(rfi)
        context.insert(job)
        project.voiceNotes.append(voiceNote)
        project.rfis.append(rfi)
        voiceNote.attachments.append(attachment)
        voiceNote.associatedRFILocalID = rfi.localID
        try context.save()

        let fetchedProjects = try context.fetch(FetchDescriptor<Project>())
        let fetchedRFIs = try context.fetch(FetchDescriptor<RFI>())
        let fetchedJobs = try context.fetch(FetchDescriptor<SyncJob>())
        let fetchedAttachments = try context.fetch(FetchDescriptor<Construction_Recorder.Attachment>())

        #expect(fetchedProjects.count == 1)
        #expect(fetchedProjects.first?.voiceNotes.count == 1)
        #expect(fetchedProjects.first?.rfis.count == 1)
        #expect(fetchedRFIs.first?.status == .readyToSync)
        #expect(fetchedRFIs.first?.attachments.count == 1)
        #expect(fetchedJobs.first?.state == .queued)
        #expect(fetchedJobs.first?.idempotencyKey == "persisted-rfi-key")
        #expect(fetchedAttachments.first?.uploadState == .local)
    }
}
