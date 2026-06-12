import Foundation
import SwiftData

@MainActor
enum ProjectSyncCoordinator {
    @discardableResult
    static func upsertProjects(
        _ summaries: [ProcoreProjectSummary],
        existingProjects: [Project],
        in context: ModelContext,
        role: String = "Field team",
        phase: String = "Active",
        defaultRFIManager: String = "Unassigned"
    ) -> [Project] {
        let now = Date()
        return summaries.map { summary in
            if let existingProject = existingProjects.first(where: { project in
                project.procoreProjectID == summary.id && project.procoreCompanyID == summary.companyID
            }) {
                existingProject.name = summary.name
                existingProject.code = summary.code
                existingProject.updatedAt = now
                return existingProject
            }

            let project = Project(
                procoreProjectID: summary.id,
                procoreCompanyID: summary.companyID,
                name: summary.name,
                code: summary.code,
                address: "",
                role: role,
                phase: phase,
                defaultRFIManager: defaultRFIManager,
                lastSyncAt: now,
                createdAt: now,
                updatedAt: now
            )
            context.insert(project)
            return project
        }
    }
}
