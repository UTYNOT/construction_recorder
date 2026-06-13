import SwiftData
import Testing
@testable import Construction_Recorder

struct SeedDataTests {
    @Test func backendModeRemovesKnownDemoRecordsOnly() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)

        SeedData.ensureSeeded(in: context, existingProjectCount: 0, includeDemoRecords: true)

        let project = try #require(try context.fetch(FetchDescriptor<Project>()).first)
        let userNote = VoiceNote(
            createdBy: "Field User",
            durationSeconds: 6,
            localAudioPath: "/tmp/real-note.m4a",
            transcript: "This is a real backend transcription from the current test.",
            state: .draft,
            project: project
        )
        context.insert(userNote)
        project.voiceNotes.append(userNote)
        try context.save()

        SeedData.removeDemoRecordsIfNeeded(in: context, backendModeEnabled: true)

        let notes = try context.fetch(FetchDescriptor<VoiceNote>())
        let rfis = try context.fetch(FetchDescriptor<RFI>())

        #expect(notes.map(\.transcript).contains(userNote.transcript))
        #expect(notes.contains { $0.transcript.contains("North stair landing") } == false)
        #expect(rfis.contains { $0.subject == "Rebar conflict at north stair landing" } == false)
        #expect(rfis.contains { $0.subject == "Sleeve missing at east corridor wall" } == false)
    }
}
