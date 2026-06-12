import Foundation

struct ProcoreDirectoryDefaults: Equatable, Sendable {
    let rfiManager: String
    let rfiManagerID: String?
    let assignees: String
    let assigneeIDs: [String]

    init(
        rfiManager: String = "",
        rfiManagerID: String? = nil,
        assignees: String = "",
        assigneeIDs: [String] = []
    ) {
        self.rfiManager = rfiManager
        self.rfiManagerID = rfiManagerID
        self.assignees = assignees
        self.assigneeIDs = assigneeIDs
    }

    var hasAnyValue: Bool {
        !rfiManager.isEmpty || !assignees.isEmpty
    }
}

enum ProcoreDirectoryDefaultResolver {
    static func resolve(from people: [DirectoryPerson], fallbackRFIManager: String = "") -> ProcoreDirectoryDefaults {
        let manager = people
            .compactMap { person -> (person: DirectoryPerson, priority: Int)? in
                let role = person.role.lowercased()
                if role.contains("rfi manager") { return (person, 0) }
                if role.contains("project manager") { return (person, 1) }
                if role.contains("manager") { return (person, 2) }
                return nil
            }
            .min { lhs, rhs in
                lhs.priority < rhs.priority
            }
            .map(\.person)

        let assigneeCandidates = Array(people
            .filter { person in
                person.id != manager?.id
            }
            .filter { person in
                let role = person.role.lowercased()
                return role.contains("engineer") || role.contains("architect") || role.contains("foreman") || role.contains("superintendent")
            }
            .prefix(3))

        return ProcoreDirectoryDefaults(
            rfiManager: manager?.name ?? fallbackRFIManager,
            rfiManagerID: manager?.id,
            assignees: assigneeCandidates.map(\.name).joined(separator: ", "),
            assigneeIDs: assigneeCandidates.map(\.id)
        )
    }
}
