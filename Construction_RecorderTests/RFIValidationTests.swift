import Foundation
import Testing
@testable import Construction_Recorder

struct RFIValidationTests {
    @Test func readyRFIHasNoMissingFields() {
        let result = RFIValidator.validateForSubmit(
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss"
        )

        #expect(result.isReadyForSubmit)
        #expect(result.missingRequiredFields.isEmpty)
    }

    @Test func whitespaceFieldsAreMissing() {
        let result = RFIValidator.validateForSubmit(
            subject: "   ",
            question: "\n",
            dueDate: nil,
            rfiManager: " ",
            assignees: "\t"
        )

        #expect(!result.isReadyForSubmit)
        #expect(result.missingRequiredFields == [.subject, .question, .dueDate, .rfiManager, .assignees])
        #expect(result.missingSummary == "Subject, Question, Due date, RFI manager, Assignees")
    }

    @Test func procoreSubmitRequiresSyncedDestinationIDs() {
        let project = Project(
            procoreProjectID: nil,
            procoreCompanyID: "C-117",
            name: "Mercer Tower",
            code: "MER-L2",
            address: "117 Mercer Street",
            role: "Superintendent",
            phase: "Structure",
            defaultRFIManager: "Nora Kim"
        )
        let rfi = RFI(
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            status: .draft,
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss",
            project: project
        )

        #expect(rfi.isReadyForSubmit)
        #expect(!rfi.isProcoreDestinationReady)
        #expect(!rfi.isReadyForProcoreSubmit)
        #expect(rfi.procoreDestinationMissingSummary == "Missing Procore project ID")
    }

    @Test func procoreSubmitIsReadyWithRequiredFieldsAndDestinationIDs() {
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
        let rfi = RFI(
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            status: .draft,
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss",
            project: project
        )

        #expect(rfi.isReadyForProcoreSubmit)
        #expect(rfi.procoreDestinationMissingSummary.isEmpty)
    }

    @Test func fakeProcoreSubmitIsIdempotentForSameKey() async throws {
        let client = FakeProcoreAPIClient()
        let request = RFISubmitRequest(
            localID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            idempotencyKey: "stable-key-123",
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            projectID: "P-2184",
            companyID: "C-117"
        )

        let firstResult = try await client.submitRFI(request)
        let secondResult = try await client.submitRFI(request)

        #expect(firstResult.procoreID == secondResult.procoreID)
        #expect(firstResult.procoreNumber == secondResult.procoreNumber)
        #expect(firstResult.procoreNumber.hasPrefix("RFI-"))
    }
}
