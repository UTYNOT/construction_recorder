import Foundation
import SwiftData
import Testing
@testable import Construction_Recorder

/// Behavioural coverage for the extracted workflow coordinator, using the same
/// in-memory store the app uses under test. Guards the move out of AppRootView.
@MainActor
struct RFIWorkflowCoordinatorTests {
    private func makeCoordinator() throws -> (RFIWorkflowCoordinator, ModelContext) {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)
        let coordinator = RFIWorkflowCoordinator(environment: .test, router: AppRouter())
        coordinator.bind(modelContext: context)
        return (coordinator, context)
    }

    @Test func selectProjectSetsSelectionAndRoutesToFeed() throws {
        let (coordinator, context) = try makeCoordinator()
        let project = Project(name: "Sandbox", code: "1234", address: "", role: "", phase: "", defaultRFIManager: "")
        context.insert(project)

        coordinator.selectProject(project)

        #expect(coordinator.environment.selectedProjectID == project.localID)
        let isFeed = { if case .feed = coordinator.router.route { return true } else { return false } }()
        #expect(isFeed)
        #expect(UserDefaults.standard.string(forKey: "obli.selectedProjectID") == project.localID.uuidString)
    }

    @Test func markClosedThenReopenFlipsStatus() throws {
        let (coordinator, context) = try makeCoordinator()
        let rfi = RFI(subject: "S", question: "Q", status: .responded, responseText: "Use option B")
        context.insert(rfi)

        coordinator.handleDetailAction(.markClosed, rfi: rfi)
        #expect(rfi.status == .closed)

        // Reopen keeps interaction alive; responded because a response exists.
        coordinator.handleDetailAction(.reopen, rfi: rfi)
        #expect(rfi.status == .responded)
    }

    @Test func deleteRFIRemovesItAndUnlinksItsNote() throws {
        let (coordinator, context) = try makeCoordinator()
        let project = Project(name: "P", code: "C", address: "", role: "", phase: "", defaultRFIManager: "")
        let rfi = RFI(subject: "S", question: "Q", status: .draft, project: project)
        let note = VoiceNote(createdBy: "Sam", durationSeconds: 5, transcript: "t", state: .draft, project: project)
        note.associatedRFILocalID = rfi.localID
        context.insert(project); context.insert(rfi); context.insert(note)

        coordinator.handleFeedAction(.deleteRFI(rfi), project: project)

        let remaining = try context.fetch(FetchDescriptor<RFI>())
        #expect(remaining.isEmpty)
        #expect(note.associatedRFILocalID == nil)
    }
}
