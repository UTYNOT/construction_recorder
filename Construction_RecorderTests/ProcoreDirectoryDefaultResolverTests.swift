import Testing
@testable import Construction_Recorder

struct ProcoreDirectoryDefaultResolverTests {
    @Test func resolvesManagerAndAssignablePeopleWithIDs() {
        let defaults = ProcoreDirectoryDefaultResolver.resolve(
            from: [
                DirectoryPerson(id: "D-1", name: "Nora Kim", role: "RFI manager"),
                DirectoryPerson(id: "D-2", name: "Elena Voss", role: "Structural engineer"),
                DirectoryPerson(id: "D-3", name: "Marco Silva", role: "Foreman"),
                DirectoryPerson(id: "D-4", name: "Ivy Chen", role: "Superintendent"),
                DirectoryPerson(id: "D-5", name: "Pat Avery", role: "Cost manager"),
            ],
            fallbackRFIManager: "Fallback Manager"
        )

        #expect(defaults.rfiManager == "Nora Kim")
        #expect(defaults.rfiManagerID == "D-1")
        #expect(defaults.assignees == "Elena Voss, Marco Silva, Ivy Chen")
        #expect(defaults.assigneeIDs == ["D-2", "D-3", "D-4"])
        #expect(defaults.hasAnyValue)
    }

    @Test func fallsBackToProjectManagerNameWithoutInventingID() {
        let defaults = ProcoreDirectoryDefaultResolver.resolve(
            from: [
                DirectoryPerson(id: "D-2", name: "Elena Voss", role: "Architect"),
            ],
            fallbackRFIManager: "Fallback Manager"
        )

        #expect(defaults.rfiManager == "Fallback Manager")
        #expect(defaults.rfiManagerID == nil)
        #expect(defaults.assignees == "Elena Voss")
        #expect(defaults.assigneeIDs == ["D-2"])
    }
}
