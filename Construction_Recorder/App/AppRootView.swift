import SwiftData
import SwiftUI

/// Thin composition root: renders the current route from `@Query` data and routes
/// every action to `RFIWorkflowCoordinator`, which owns the workflow + state.
/// `@Query` stays here (it drives list re-render); behavior lives in the coordinator.
struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.name) private var projects: [Project]
    @Query(sort: \RFI.updatedAt, order: .reverse) private var rfis: [RFI]
    @Query(sort: \VoiceNote.updatedAt, order: .reverse) private var voiceNotes: [VoiceNote]
    @Query(sort: \SyncJob.updatedAt, order: .reverse) private var syncJobRecords: [SyncJob]
    @State private var coordinator = RFIWorkflowCoordinator()

    private var environment: AppEnvironment { coordinator.environment }
    private var router: AppRouter { coordinator.router }

    private var selectedProject: Project? {
        if let selectedProjectID = environment.selectedProjectID {
            projects.first { $0.localID == selectedProjectID }
        } else {
            projects.first
        }
    }

    var body: some View {
        @Bindable var coordinator = coordinator
        return NavigationStack {
            Group {
                switch router.route {
                case .login:
                    LoginView(
                        authService: environment.authService,
                        onOAuthStarted: coordinator.handleOAuthStarted,
                        onSignIn: coordinator.handleSignedInSession,
                        onAuthFailed: coordinator.handleAuthFailed
                    )
                case .projectPicker:
                    ProjectPickerView(projects: projects, refreshErrorMessage: coordinator.projectRefreshErrorMessage) { project in
                        coordinator.selectProject(project)
                    }
                case .feed:
                    if let selectedProject {
                        let selectedRFIs = rfisForSelectedProject(selectedProject)
                        ProjectFeedView(
                            project: selectedProject,
                            rfis: selectedRFIs,
                            voiceNotes: voiceNotesForSelectedProject(selectedProject),
                            syncState: syncState(for: selectedProject, rfis: selectedRFIs),
                            audioRecorderService: environment.audioRecorderService,
                            tab: $coordinator.feedTab
                        ) { action in
                            coordinator.handleFeedAction(action, project: selectedProject)
                        }
                    } else {
                        EmptyProjectView()
                    }
                case .recording(let project):
                    RecordingView(project: project, audioRecorderService: environment.audioRecorderService) { result in
                        coordinator.handleRecordingResult(result, project: project)
                    }
                case .recordMore(let voiceNote):
                    if let project = voiceNote.project {
                        RecordingView(project: project, audioRecorderService: environment.audioRecorderService) { result in
                            coordinator.handleRecordMoreResult(result, voiceNote: voiceNote)
                        }
                    } else {
                        EmptyProjectView()
                    }
                case .voiceNoteEdit(let voiceNote):
                    VoiceNoteEditView(
                        voiceNote: voiceNote,
                        attachmentStore: environment.attachmentStore,
                        audioPlaybackService: environment.audioPlaybackService,
                        isNetworkReachable: coordinator.isNetworkReachable,
                        statusMessage: coordinator.voiceNoteMessage
                    ) { action in
                        coordinator.handleVoiceNoteEditAction(action, voiceNote: voiceNote)
                    }
                case .review(let rfi):
                    ReviewRFIView(
                        rfi: rfi,
                        attachmentStore: environment.attachmentStore,
                        rfiManagers: coordinator.settingsManagers,
                        assigneePeople: coordinator.settingsAssignees,
                        savedLocations: rfi.project?.savedLocations ?? [],
                        isEditingExisting: coordinator.isEditingRFI
                    ) { action in
                        coordinator.handleReviewAction(action, rfi: rfi)
                    }
                case .preview(let rfi):
                    PreviewRFIView(
                        rfi: rfi,
                        isNetworkReachable: coordinator.isNetworkReachable,
                        isSubmitting: coordinator.submittingRFILocalIDs.contains(rfi.localID)
                    ) { action in
                        coordinator.handlePreviewAction(action, rfi: rfi)
                    }
                case .detail(let rfi):
                    RFIDetailView(
                        rfi: rfi,
                        syncJobs: syncJobs(for: rfi),
                        onAction: { action in coordinator.handleDetailAction(action, rfi: rfi) },
                        onBack: { router.back() },
                        onOpenAttachment: { attachment in await coordinator.downloadResponseAttachment(attachment, for: rfi) }
                    )
                case .logNote(let rfi):
                    LogRFINoteView(rfi: rfi, isPostSubmit: coordinator.cameFromDetailForNote) { noteText in
                        coordinator.saveLoggedNote(noteText, for: rfi)
                    } onCancel: {
                        coordinator.cancelLoggedNote()
                    }
                case .settings:
                    SettingsView(
                        user: environment.currentUser,
                        authState: environment.authConnectionState,
                        sessionExpiresAt: environment.authSessionExpiresAt,
                        project: selectedProject,
                        rfiManagers: coordinator.settingsManagers,
                        assigneePeople: coordinator.settingsAssignees,
                        onReconnect: { router.route = .login },
                        onSignOut: { coordinator.signOut() },
                        onSaveDefaults: { _ = coordinator.saveContext("save project defaults") }
                    ) {
                        router.back()
                    }
                }
            }
            .background(ObliColors.slate50.ignoresSafeArea())
        }
        // Honor the user's text-size setting, but cap growth so dense RFI layouts
        // (pickers, sync rows) stay usable at the largest accessibility sizes.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .alert("Local save failed", isPresented: persistenceErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(coordinator.persistenceErrorMessage ?? "Obli could not save the latest local change.")
        }
        .task {
            coordinator.bind(modelContext: modelContext)
            await coordinator.bootstrap()
        }
        .onOpenURL { url in
            Task { await coordinator.completeProcoreOAuth(callbackURL: url) }
        }
    }

    // MARK: - Rendering helpers (read @Query so the view re-renders on changes)

    private func rfisForSelectedProject(_ project: Project) -> [RFI] {
        rfis
            .filter { $0.project?.localID == project.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func voiceNotesForSelectedProject(_ project: Project) -> [VoiceNote] {
        voiceNotes
            .filter { $0.project?.localID == project.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func syncJobs(for rfi: RFI) -> [SyncJob] {
        syncJobRecords
            .filter { $0.entityLocalID == rfi.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func syncState(for project: Project, rfis: [RFI]) -> SyncStrip.State {
        let failedCount = rfis.filter { $0.status == .syncFailed }.count
        if failedCount > 0 {
            return .failed("\(failedCount) RFI\(failedCount == 1 ? "" : "s") need sync attention")
        }
        let pendingCount = rfis.filter { [.draft, .readyToSync, .syncing].contains($0.status) }.count
        if !coordinator.isNetworkReachable {
            return .offline
        }
        return pendingCount == 0 ? .synced(project.lastSyncAt) : .pending(pendingCount)
    }

    private var persistenceErrorBinding: Binding<Bool> {
        Binding {
            coordinator.persistenceErrorMessage != nil
        } set: { isPresented in
            if !isPresented { coordinator.persistenceErrorMessage = nil }
        }
    }
}

private struct EmptyProjectView: View {
    var body: some View {
        VStack(spacing: ObliSpacing.lg) {
            Image(systemName: "building.2")
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(ObliColors.slate400)

            Text("No project selected")
                .font(ObliTypography.title())

            Text("Create or sync a project before recording field notes.")
                .font(ObliTypography.body())
                .foregroundStyle(ObliColors.slate600)
                .multilineTextAlignment(.center)
        }
        .padding(ObliSpacing.xl)
    }
}
