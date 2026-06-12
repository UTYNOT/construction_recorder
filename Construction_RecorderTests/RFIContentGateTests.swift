import Testing
@testable import Construction_Recorder

struct RFIContentGateTests {
    @Test func rejectsNonRFINotesEvenWithTranscriptText() {
        let fields: [ExtractedRFIField] = []

        #expect(RFIContentGate.isReviewable(transcript: "Testing the microphone, hello hello.", fields: fields) == false)
    }

    @Test func requiresSubjectAndQuestionBeforeReview() {
        let fields = [
            ExtractedRFIField(key: "subject", label: "Subject", value: "Rebar conflict", source: .fromNote, confidence: 0.9, isRequired: true),
        ]

        #expect(RFIContentGate.isReviewable(transcript: "Need direction on rebar conflict.", fields: fields) == false)
    }

    @Test func rejectsLowConfidenceCoreFields() {
        let fields = [
            ExtractedRFIField(key: "subject", label: "Subject", value: "Maybe an issue", source: .obli, confidence: 0.3, isRequired: true),
            ExtractedRFIField(key: "question", label: "Question", value: "Maybe ask someone?", source: .obli, confidence: 0.42, isRequired: true),
            ExtractedRFIField(key: "location", label: "Location", value: "Grid C4", source: .fromNote, confidence: 0.95, isRequired: false),
        ]

        #expect(RFIContentGate.isReviewable(transcript: "This might be something, not sure.", fields: fields) == false)
    }

    @Test func acceptsRecognizedRFIContent() {
        let fields = [
            ExtractedRFIField(key: "subject", label: "Subject", value: "Rebar conflict at grid C4", source: .fromNote, confidence: 0.9, isRequired: true),
            ExtractedRFIField(key: "question", label: "Question", value: "Should rebar or embed plate move before pour?", source: .obli, confidence: 0.82, isRequired: true),
            ExtractedRFIField(key: "location", label: "Location", value: "Grid C4", source: .fromNote, confidence: 0.7, isRequired: false),
        ]

        #expect(RFIContentGate.isReviewable(transcript: "Need direction before pour at grid C4.", fields: fields))
    }
}
