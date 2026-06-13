import Testing
@testable import Construction_Recorder

struct VoiceNoteActionPolicyTests {
    @Test func retryTranscriptionShowsForEmptyTranscriptOrTranscriptionFailure() {
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "", statusMessage: nil))
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "   ", statusMessage: nil))
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "Existing text", statusMessage: "Transcription failed: backend unavailable"))
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "Existing text", statusMessage: "OpenAI returned an empty transcript."))
    }

    @Test func retryTranscriptionHidesAfterSuccessfulTranscript() {
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "The stair landing needs a field decision.", statusMessage: nil) == false)
        #expect(VoiceNoteActionPolicy.shouldShowRetryTranscription(transcript: "Keep as a note.", statusMessage: "Obli did not find enough RFI detail in this note.") == false)
    }

    @Test func rfiReviewHidesAfterNonRFIDetection() {
        #expect(VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: nil))
        #expect(VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: "Transcription failed: backend unavailable"))
        #expect(VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: "Obli did not find enough RFI detail in this note. Keep it as a voice note.") == false)
    }

    @Test func rfiReviewReappearsOnceGateMessageCleared() {
        // After the gate rejects a note the review action is hidden...
        #expect(VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: "Obli did not find enough RFI detail in this note.") == false)
        // ...but editing the transcript clears that message (-> nil), re-enabling
        // "Continue to RFI review" so the corrected text can be re-evaluated.
        #expect(VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: nil))
    }
}
