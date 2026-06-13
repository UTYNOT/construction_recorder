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
        defaultRFIManager: String = "Unassigned",
        pruneMissing: Bool = false
    ) -> [Project] {
        let now = Date()
        let result = summaries.map { summary in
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

        // Reconcile: drop local projects Procore no longer returns (e.g. stale
        // seed/fake projects from a prior mock run). Only call this after a
        // successful, non-empty connected fetch so we never wipe on a failure.
        if pruneMissing {
            let keepKeys = Set(summaries.map { "\($0.companyID)|\($0.id)" })
            for project in existingProjects {
                let key = "\(project.procoreCompanyID ?? "")|\(project.procoreProjectID ?? "")"
                if !keepKeys.contains(key) {
                    context.delete(project)
                }
            }
        }

        return result
    }
}
