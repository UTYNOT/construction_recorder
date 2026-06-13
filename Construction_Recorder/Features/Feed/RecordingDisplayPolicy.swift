import Foundation

/// How a recording (voice note) should be labelled in the Activity list.
/// Every recording is shown regardless of quality — this only decides the badge.
enum RecordingBadge: Equatable {
    /// Captured and transcribed, not yet turned into an RFI.
    case transcribed
    /// Captured but transcription is empty or failed — still listed so the user
    /// can replay, retry, or record more.
    case needsTranscription
    /// This recording was turned into an RFI draft/submission.
    case convertedToRFI
}

/// Pure, unit-testable classification so the Activity list and tests agree on
/// what each recording's status is. No SwiftUI here.
enum RecordingDisplayPolicy {
    static func badge(forAssociatedRFI associatedRFILocalID: UUID?, transcript: String) -> RecordingBadge {
        if associatedRFILocalID != nil {
            return .convertedToRFI
        }
        return transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? .needsTranscription
            : .transcribed
    }

    static func badge(for note: VoiceNote) -> RecordingBadge {
        badge(forAssociatedRFI: note.associatedRFILocalID, transcript: note.transcript)
    }
}
