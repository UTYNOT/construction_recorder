import Foundation

enum RFIContentGate {
    static func isReviewable(transcript: String, fields: [ExtractedRFIField]) -> Bool {
        let trimmedTranscript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedTranscript.count >= 12 else { return false }

        let hasSubject = hasConfidentValue(for: "subject", fields: fields)
        let hasQuestion = hasConfidentValue(for: "question", fields: fields)

        return hasSubject && hasQuestion
    }

    private static func hasConfidentValue(for key: String, fields: [ExtractedRFIField]) -> Bool {
        fields.contains { field in
            field.key == key &&
                field.confidence >= 0.55 &&
                !field.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
