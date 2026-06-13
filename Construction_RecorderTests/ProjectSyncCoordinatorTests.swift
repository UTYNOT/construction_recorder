import Foundation
import SwiftData
import Testing
@testable import Construction_Recorder

@MainActor
struct ProjectSyncCoordinatorTests {
    @Test func upsertUpdatesExistingProjectByProcoreIDs() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)
        let existingProject = Project(
            procoreProjectID: "P-2184",
            procoreCompanyID: "C-117",
            name: "Old Mercer",
            code: "OLD",
            address: "120 Mercer Street",
            role: "Superintendent",
            phase: "Level 2 structure",
            defaultRFIManager: "Nora Kim"
        )
        context.insert(existingProject)

        let syncedProjects = ProjectSyncCoordinator.upsertProjects(
            [
                ProcoreProjectSummary(
                    id: "P-2184",
                    companyID: "C-117",
                    name: "Mercer Tower",
                    code: "MER-L2"
                ),
            ],
            existingProjects: [existingProject],
            in: context
        )
        try context.save()

        let fetchedProjects = try context.fetch(FetchDescriptor<Project>())
        #expect(fetchedProjects.count == 1)
        #expect(syncedProjects.first?.localID == existingProject.localID)
        #expect(fetchedProjects.first?.name == "Mercer Tower")
        #expect(fetchedProjects.first?.code == "MER-L2")
        #expect(fetchedProjects.first?.address == "120 Mercer Street")
        #expect(fetchedProjects.first?.defaultRFIManager == "Nora Kim")
        #expect(fetchedProjects.first?.isProcoreDestinationReady == true)
    }

    @Test func pruneMissingDropsStaleProjectsNotReturnedByProcore() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)

        // Stale fakes persisted from a prior mock run.
        let staleMercer = Project(procoreProjectID: "P-2184", procoreCompanyID: "C-117", name: "Mercer Tower", code: "MER-L2", address: "", role: "Field team", phase: "Active", defaultRFIManager: "")
        let staleHarbor = Project(procoreProjectID: "P-3021", procoreCompanyID: "C-117", name: "Harbor Yard", code: "HY-SITE", address: "", role: "Field team", phase: "Active", defaultRFIManager: "")
        context.insert(staleMercer)
        context.insert(staleHarbor)

        // A real connected fetch returns only the sandbox project.
        _ = ProjectSyncCoordinator.upsertProjects(
            [ProcoreProjectSummary(id: "330532", companyID: "4284741", name: "Sandbox Test Project", code: "1234")],
            existingProjects: [staleMercer, staleHarbor],
            in: context,
            pruneMissing: true
        )
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Project>())
        #expect(fetched.count == 1)
        #expect(fetched.first?.procoreProjectID == "330532")
        #expect(fetched.contains { $0.procoreCompanyID == "C-117" } == false)
    }

    @Test func pruneMissingDefaultsOffSoNormalUpsertKeepsExisting() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)
        let keep = Project(procoreProjectID: "P-9", procoreCompanyID: "C-9", name: "Keep", code: "K", address: "", role: "", phase: "", defaultRFIManager: "")
        context.insert(keep)

        _ = ProjectSyncCoordinator.upsertProjects(
            [ProcoreProjectSummary(id: "330532", companyID: "4284741", name: "Sandbox Test Project", code: "1234")],
            existingProjects: [keep],
            in: context
        )
        try context.save()

        // Without pruneMissing, the existing project is retained alongside the new one.
        let fetched = try context.fetch(FetchDescriptor<Project>())
        #expect(fetched.count == 2)
    }

    @Test func upsertCreatesMissingProcoreProjects() throws {
        let container = try ModelContainerFactory.makeModelContainer(inMemory: true)
        let context = ModelContext(container)

        let syncedProjects = ProjectSyncCoordinator.upsertProjects(
            [
                ProcoreProjectSummary(
                    id: "P-3021",
                    companyID: "C-117",
                    name: "Harbor Yard",
                    code: "HY-SITE"
                ),
            ],
            existingProjects: [],
            in: context
        )
        try context.save()

        let fetchedProjects = try context.fetch(FetchDescriptor<Project>())
        #expect(fetchedProjects.count == 1)
        #expect(syncedProjects.first?.name == "Harbor Yard")
        #expect(fetchedProjects.first?.procoreProjectID == "P-3021")
        #expect(fetchedProjects.first?.procoreCompanyID == "C-117")
        #expect(fetchedProjects.first?.role == "Field team")
        #expect(fetchedProjects.first?.phase == "Active")
        #expect(fetchedProjects.first?.defaultRFIManager == "Unassigned")
        #expect(fetchedProjects.first?.isProcoreDestinationReady == true)
    }
}
