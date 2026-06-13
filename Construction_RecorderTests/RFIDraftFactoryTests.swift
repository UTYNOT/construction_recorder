import Foundation
import Testing
@testable import Construction_Recorder

struct RFIDraftFactoryTests {
    private func makeProject() -> Project {
        Project(name: "Sandbox Test Project", code: "1234", address: "", role: "", phase: "", defaultRFIManager: "")
    }

    private func makeVoiceNote(_ project: Project) -> VoiceNote {
        VoiceNote(createdBy: "Sam Carter", durationSeconds: 6, transcript: "rebar clash at grid c4", state: .draft, project: project)
    }

    @Test func emptyExtractionNeverFabricatesSubjectOrQuestion() {
        let project = makeProject()
        let note = makeVoiceNote(project)

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: [])

        #expect(rfi.subject.isEmpty)
        #expect(rfi.question.isEmpty)
        let subjectField = rfi.fields.first { $0.key == "subject" }
        #expect(subjectField?.value.isEmpty == true)
        #expect(subjectField?.source == .required)
        #expect(subjectField?.confidence == 0)
    }

    @Test func usesExtractedSubjectAndQuestion() {
        let project = makeProject()
        let note = makeVoiceNote(project)
        let fields = [
            ExtractedRFIField(key: "subject", label: "Subject", value: "Rebar clash", source: .fromNote, confidence: 0.9, isRequired: true),
            ExtractedRFIField(key: "question", label: "Question", value: "Confirm direction?", source: .fromNote, confidence: 0.9, isRequired: true),
        ]

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: fields)

        #expect(rfi.subject == "Rebar clash")
        #expect(rfi.question == "Confirm direction?")
    }

    @Test func rfiThreadEntryRoundTrips() throws {
        let entry = RFIThreadEntry(id: "100711", author: "Nora Kim", body: "Use option B", createdAt: Date(timeIntervalSince1970: 1000), isQuestion: false)
        let data = try JSONEncoder().encode([entry])
        let decoded = try JSONDecoder().decode([RFIThreadEntry].self, from: data)
        #expect(decoded == [entry])
    }

    @Test func rfiHoldsConversationThread() {
        let rfi = RFI(subject: "S", question: "Q", status: .awaitingResponse)
        rfi.thread = [
            RFIThreadEntry(id: "q", author: "You", body: "What material?", createdAt: nil, isQuestion: true),
            RFIThreadEntry(id: "a1", author: "Architect", body: "Wood", createdAt: nil, isQuestion: false),
        ]
        #expect(rfi.thread.count == 2)
        #expect(rfi.thread.first?.isQuestion == true)
    }

    @Test func linkedDraftReturnsOnlyTheMatchingDraft() {
        let project = makeProject()
        let draft = RFI(subject: "Draft", question: "q?", status: .draft, project: project)
        let submitted = RFI(subject: "Submitted", question: "q?", status: .awaitingResponse, project: project)

        // matches the linked draft
        #expect(RFIDraftFactory.linkedDraft(associatedRFILocalID: draft.localID, in: [draft, submitted])?.localID == draft.localID)
        // never returns a non-draft (submitted) RFI
        #expect(RFIDraftFactory.linkedDraft(associatedRFILocalID: submitted.localID, in: [draft, submitted]) == nil)
        // nil id or no match
        #expect(RFIDraftFactory.linkedDraft(associatedRFILocalID: nil, in: [draft]) == nil)
        #expect(RFIDraftFactory.linkedDraft(associatedRFILocalID: UUID(), in: [draft]) == nil)
    }

    @Test func usesProjectDefaultsWhenExtractionEmpty() {
        let project = Project(
            name: "Sandbox Test Project", code: "1234", address: "", role: "", phase: "", defaultRFIManager: "Nora Kim",
            defaultRFIManagerProcoreID: "99519",
            defaultAssignees: "Tony", defaultAssigneeProcoreIDs: ["100299"],
            defaultLocation: "Level 2", defaultResponsibleContractor: "Acme Concrete", defaultSpecification: "03 30 00"
        )
        let note = makeVoiceNote(project)

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: [])

        #expect(rfi.rfiManager == "Nora Kim")
        #expect(rfi.rfiManagerProcoreID == "99519")
        #expect(rfi.assignees == "Tony")
        #expect(rfi.assigneeProcoreIDs == ["100299"])
        #expect(rfi.location == "Level 2")
        #expect(rfi.responsibleContractor == "Acme Concrete")
        #expect(rfi.specification == "03 30 00")
    }

    @Test func extractedValueBeatsProjectDefault() {
        let project = Project(name: "P", code: "C", address: "", role: "", phase: "", defaultRFIManager: "Nora Kim", defaultLocation: "Level 2")
        let note = makeVoiceNote(project)
        let fields = [ExtractedRFIField(key: "location", label: "Location", value: "Grid C4", source: .fromNote, confidence: 0.9, isRequired: false)]

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: fields)

        #expect(rfi.location == "Grid C4")
    }

    @Test func voiceNoteAttachmentsFlowOntoDerivedRFI() {
        let project = makeProject()
        let note = makeVoiceNote(project)
        let photo = Attachment(
            localFilePath: "/tmp/jobsite.jpg",
            mimeType: "image/jpeg",
            uploadState: .local,
            projectName: project.name,
            uploadedBy: "Sam Carter",
            voiceNote: note
        )
        note.attachments = [photo]

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: [])

        // The same file is evidence on the RFI without leaving the note.
        #expect(rfi.attachments.map(\.localID) == [photo.localID])
        #expect(note.attachments.map(\.localID) == [photo.localID])
        #expect(photo.rfi?.localID == rfi.localID)
    }

    @Test func directoryDefaultManagerAppliedWithProcoreSourceAndID() {
        let project = makeProject()
        let note = makeVoiceNote(project)
        let defaults = ProcoreDirectoryDefaults(rfiManager: "Nora Kim", rfiManagerID: "99519")

        let rfi = RFIDraftFactory.makeDraftRFI(from: note, project: project, extractedFields: [], directoryDefaults: defaults)

        #expect(rfi.rfiManager == "Nora Kim")
        #expect(rfi.rfiManagerProcoreID == "99519")
        let managerField = rfi.fields.first { $0.key == "rfiManager" }
        #expect(managerField?.source == .procore)
    }
}
