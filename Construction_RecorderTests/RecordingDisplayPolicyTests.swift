import Foundation
import Testing
@testable import Construction_Recorder

struct RecordingDisplayPolicyTests {
    @Test func transcribedRecordingWithoutRFIIsTranscribed() {
        let badge = RecordingDisplayPolicy.badge(forAssociatedRFI: nil, transcript: "rebar clash at grid c4")
        #expect(badge == .transcribed)
    }

    @Test func emptyTranscriptNeedsTranscription() {
        #expect(RecordingDisplayPolicy.badge(forAssociatedRFI: nil, transcript: "") == .needsTranscription)
        #expect(RecordingDisplayPolicy.badge(forAssociatedRFI: nil, transcript: "   \n ") == .needsTranscription)
    }

    @Test func recordingWithAssociatedRFIIsConverted() {
        // Converted wins even if the transcript is non-empty.
        let badge = RecordingDisplayPolicy.badge(forAssociatedRFI: UUID(), transcript: "anything")
        #expect(badge == .convertedToRFI)
    }

    @Test func convertedTakesPrecedenceOverEmptyTranscript() {
        let badge = RecordingDisplayPolicy.badge(forAssociatedRFI: UUID(), transcript: "")
        #expect(badge == .convertedToRFI)
    }

    @Test func policyMatchesVoiceNoteConvenience() {
        let project = Project(name: "Sandbox Test Project", code: "1234", address: "", role: "", phase: "", defaultRFIManager: "")
        let note = VoiceNote(createdBy: "Sam Carter", durationSeconds: 5, transcript: "valid issue text", state: .draft, project: project)
        #expect(RecordingDisplayPolicy.badge(for: note) == .transcribed)

        note.associatedRFILocalID = UUID()
        #expect(RecordingDisplayPolicy.badge(for: note) == .convertedToRFI)
    }
}
