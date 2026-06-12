import SwiftData
import SwiftUI

struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.name) private var projects: [Project]
    @Query(sort: \RFI.updatedAt, order: .reverse) private var rfis: [RFI]
    @Query(sort: \SyncJob.updatedAt, order: .reverse) private var syncJobRecords: [SyncJob]
    @Query(sort: \UserAccount.updatedAt, order: .reverse) private var userAccounts: [UserAccount]
    @AppStorage("obli.selectedProjectID") private var storedSelectedProjectID = ""
    @State private var environment = AppEnvironment.live
    @State private var router = AppRouter()
    @State private var persistenceErrorMessage: String?
    @State private var isNetworkReachable = true
    @State private var submittingRFILocalIDs: Set<UUID> = []
    @State private var noteReturnRoute: AppRoute?
    @State private var projectRefreshErrorMessage: String?
    @State private var voiceNoteMessage: String?

    private var selectedProject: Project? {
        if let selectedProjectID = environment.selectedProjectID {
            projects.first { $0.localID == selectedProjectID }
        } else {
            projects.first
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch router.route {
                case .login:
                    LoginView(
                        authService: environment.authService,
                        onOAuthStarted: handleOAuthStarted,
                        onSignIn: handleSignedInSession,
                        onAuthFailed: handleAuthFailed
                    )
                case .projectPicker:
                    ProjectPickerView(projects: projects, refreshErrorMessage: projectRefreshErrorMessage) { project in
                        environment.selectedProjectID = project.localID
                        storedSelectedProjectID = project.localID.uuidString
                        router.showFeed()
                    }
                case .feed:
                    if let selectedProject {
                        let selectedRFIs = rfisForSelectedProject(selectedProject)
                        ProjectFeedView(project: selectedProject, rfis: selectedRFIs, syncState: syncState(for: selectedProject, rfis: selectedRFIs)) { action in
                            handleFeedAction(action, project: selectedProject)
                        }
                    } else {
                        EmptyProjectView()
                    }
                case .recording(let project):
                    RecordingView(project: project, audioRecorderService: environment.audioRecorderService) { result in
                        handleRecordingResult(result, project: project)
                    }
                case .voiceNoteEdit(let voiceNote):
                    VoiceNoteEditView(
                        voiceNote: voiceNote,
                        attachmentStore: environment.attachmentStore,
                        audioPlaybackService: environment.audioPlaybackService,
                        statusMessage: voiceNoteMessage
                    ) { action in
                        handleVoiceNoteEditAction(action, voiceNote: voiceNote)
                    }
                case .review(let rfi):
                    ReviewRFIView(rfi: rfi) { action in
                        handleReviewAction(action, rfi: rfi)
                    }
                case .preview(let rfi):
                    PreviewRFIView(
                        rfi: rfi,
                        isNetworkReachable: isNetworkReachable,
                        isSubmitting: submittingRFILocalIDs.contains(rfi.localID)
                    ) { action in
                        handlePreviewAction(action, rfi: rfi)
                    }
                case .detail(let rfi):
                    RFIDetailView(rfi: rfi, syncJobs: syncJobs(for: rfi)) { action in
                        handleDetailAction(action, rfi: rfi)
                    } onBack: {
                        router.showFeed()
                    }
                case .logNote(let rfi):
                    LogRFINoteView(rfi: rfi, isPostSubmit: noteReturnRoute != nil) { noteText in
                        rfi.aiContextAccepted = false
                        rfi.loggedNote = noteText
                        rfi.updatedAt = Date()
                        let returnRoute = noteReturnRoute ?? .review(rfi)
                        noteReturnRoute = nil
                        if saveContext("save RFI note") {
                            if case .detail = returnRoute {
                                queueRFINoteSync(for: rfi)
                            }
                            router.route = returnRoute
                        }
                    } onCancel: {
                        let returnRoute = noteReturnRoute ?? .review(rfi)
                        noteReturnRoute = nil
                        router.route = returnRoute
                    }
                case .settings:
                    SettingsView(
                        user: environment.currentUser,
                        authState: environment.authConnectionState,
                        sessionExpiresAt: environment.authSessionExpiresAt,
                        onReconnect: {
                            router.route = .login
                        },
                        onSignOut: {
                            signOut()
                        }
                    ) {
                        router.showFeed()
                    }
                }
            }
            .background(ObliColors.slate50.ignoresSafeArea())
        }
        .alert("Local save failed", isPresented: persistenceErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(persistenceErrorMessage ?? "Obli could not save the latest local change.")
        }
        .task {
            logRuntimeMode()
            SeedData.ensureSeeded(
                in: modelContext,
                existingProjectCount: projects.count,
                includeDemoRecords: !environment.config.backendEnabled
            )
            SeedData.removeDemoRecordsIfNeeded(in: modelContext, backendModeEnabled: environment.config.backendEnabled)
            await restoreSessionIfPossible()
            await refreshNetworkState()
            await drainSyncQueueIfReachable()
            await observeNetworkReachability()
        }
        .onOpenURL { url in
            Task {
                await completeProcoreOAuth(callbackURL: url)
            }
        }
    }

    private func rfisForSelectedProject(_ project: Project) -> [RFI] {
        rfis
            .filter { $0.project?.localID == project.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func syncJobs(for rfi: RFI) -> [SyncJob] {
        syncJobRecords
            .filter { $0.entityLocalID == rfi.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func createRFIJobs(for rfi: RFI) -> [SyncJob] {
        syncJobs(for: rfi)
            .filter { $0.operation == .createRFI }
    }

    private func actionableSyncJob(for rfi: RFI) -> SyncJob? {
        let jobs = syncJobs(for: rfi)
        let priority: [SyncOperation] = [.createRFI, .uploadAttachment, .logRFINote, .fetchStatus]

        for operation in priority {
            if let job = jobs.first(where: { $0.operation == operation && ($0.state == .failed || $0.state == .queued || $0.state == .conflict) }) {
                return job
            }
        }

        return jobs.first { $0.state == .running } ?? jobs.first
    }

    private func syncState(for project: Project, rfis: [RFI]) -> SyncStrip.State {
        let failedCount = rfis.filter { $0.status == .syncFailed }.count
        if failedCount > 0 {
            return .failed("\(failedCount) RFI\(failedCount == 1 ? "" : "s") need sync attention")
        }

        let pendingCount = rfis.filter { [.draft, .readyToSync, .syncing].contains($0.status) }.count
        if !isNetworkReachable {
            return .offline
        }

        return pendingCount == 0 ? .synced(project.lastSyncAt) : .pending(pendingCount)
    }

    private func refreshNetworkState() async {
        isNetworkReachable = await environment.networkMonitor.isReachable
    }

    private func observeNetworkReachability() async {
        let updates = await environment.networkMonitor.reachabilityUpdates()
        for await isReachable in updates {
            isNetworkReachable = isReachable
            if isReachable {
                await drainSyncQueueIfReachable()
            }
        }
    }

    private var syncQueueProcessor: SyncQueueProcessor {
        SyncQueueProcessor(procoreAPIClient: environment.procoreAPIClient) { action in
            saveContext(action)
        }
    }

    private func drainSyncQueueIfReachable() async {
        await syncQueueProcessor.drainCreateRFIQueue(jobs: syncJobRecords, rfis: rfis, isNetworkReachable: isNetworkReachable)
    }

    private func syncCreateRFIJob(_ job: SyncJob) async {
        await syncQueueProcessor.syncCreateRFIJob(job, jobs: syncJobRecords, rfis: rfis, isNetworkReachable: isNetworkReachable)
    }

    private func syncRFINoteJob(_ job: SyncJob) async {
        await syncQueueProcessor.syncRFINoteJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
    }

    private func handleFeedAction(_ action: ProjectFeedView.Action, project: Project) {
        switch action {
        case .startRecording:
            voiceNoteMessage = nil
            router.route = .recording(project)
        case .openRFI(let rfi):
            if rfi.status == .draft {
                router.route = .review(rfi)
            } else {
                router.route = .detail(rfi)
            }
        case .openSettings:
            router.route = .settings
        case .changeProject:
            router.showProjectPicker()
        }
    }

    private func handleOAuthStarted(_ start: ProcoreOAuthStart) {
        environment.authConnectionState = .connecting
        _ = start.state
    }

    private func handleSignedInSession(_ session: AuthSession) {
        upsertSignedInUser(session)
        environment.authConnectionState = session.isProcoreConnected ? .connected : .disconnected
        environment.authSessionExpiresAt = session.expiresAt

        if saveContext("save signed-in user") {
            Task {
                await refreshProcoreProjects()
            }
            router.showProjectPicker()
        }
    }

    private func handleAuthFailed(_ message: String) {
        environment.authConnectionState = .failed(message)
        if let currentUser = environment.currentUser {
            currentUser.lastAuthError = message
            currentUser.procoreConnectionState = "Login error"
            currentUser.updatedAt = Date()
            _ = saveContext("save auth failure")
        }
    }

    private func signOut() {
        Task {
            await environment.authService.signOut()
            environment.currentUser = nil
            environment.selectedProjectID = nil
            environment.authConnectionState = .signedOut
            environment.authSessionExpiresAt = nil
            storedSelectedProjectID = ""
            router.route = .login
        }
    }

    private func completeProcoreOAuth(callbackURL: URL) async {
        environment.authConnectionState = .connecting
        do {
            let session = try await environment.authService.completeProcoreOAuth(callbackURL: callbackURL)
            handleSignedInSession(session)
        } catch {
            handleAuthFailed(error.localizedDescription)
        }
    }

    private func upsertSignedInUser(_ session: AuthSession) {
        let signedInUser = session.user
        if let existingUser = userAccounts.first(where: { $0.email == signedInUser.email }) {
            existingUser.authProvider = "Procore"
            existingUser.displayName = signedInUser.displayName
            existingUser.procoreUserID = signedInUser.procoreUserID
            existingUser.procoreCompanyID = signedInUser.procoreCompanyID
            existingUser.procoreConnectionState = session.isProcoreConnected ? "Connected" : "Disconnected"
            existingUser.sessionExpiresAt = session.expiresAt
            existingUser.lastAuthError = nil
            existingUser.updatedAt = Date()
            environment.currentUser = existingUser
        } else {
            let user = UserAccount(
                authProvider: "Procore",
                displayName: signedInUser.displayName,
                email: signedInUser.email,
                procoreUserID: signedInUser.procoreUserID,
                procoreCompanyID: signedInUser.procoreCompanyID,
                procoreConnectionState: session.isProcoreConnected ? "Connected" : "Disconnected",
                sessionExpiresAt: session.expiresAt
            )
            modelContext.insert(user)
            environment.currentUser = user
        }
    }

    private func restoreSessionIfPossible() async {
        if !environment.config.procoreEnabled {
            await restoreLocalMockSession()
            return
        }

        do {
            if let session = try await environment.authService.restoreSession() {
                upsertSignedInUser(session)
                environment.authConnectionState = session.isProcoreConnected ? .connected : .disconnected
                environment.authSessionExpiresAt = session.expiresAt
                _ = saveContext("restore signed-in user")
                await refreshProcoreProjects()
            } else if environment.currentUser == nil {
                environment.currentUser = userAccounts.first
                environment.authConnectionState = environment.currentUser == nil ? .signedOut : .expired
            }
        } catch {
            handleAuthFailed(error.localizedDescription)
            if environment.currentUser == nil {
                environment.currentUser = userAccounts.first
            }
        }

        if environment.selectedProjectID == nil,
           let storedID = UUID(uuidString: storedSelectedProjectID),
           projects.contains(where: { $0.localID == storedID }) {
            environment.selectedProjectID = storedID
        }

        guard environment.currentUser != nil else {
            router.route = .login
            return
        }

        if environment.selectedProjectID != nil {
            router.showFeed()
        } else {
            router.showProjectPicker()
        }
    }

    private func restoreLocalMockSession() async {
        do {
            if let session = try await environment.authService.restoreSession() {
                upsertSignedInUser(session)
                environment.authConnectionState = .connected
                environment.authSessionExpiresAt = session.expiresAt
                _ = saveContext("restore local mock user")
                await refreshProcoreProjects()
            } else {
                environment.currentUser = userAccounts.first
            }
        } catch {
            environment.currentUser = userAccounts.first
        }

        if environment.selectedProjectID == nil,
           let storedID = UUID(uuidString: storedSelectedProjectID),
           projects.contains(where: { $0.localID == storedID }) {
            environment.selectedProjectID = storedID
        }

        if environment.selectedProjectID != nil {
            router.showFeed()
        } else {
            router.showProjectPicker()
        }
    }

    private func refreshProcoreProjects() async {
        guard environment.authConnectionState == .connected else { return }

        do {
            let summaries = try await environment.procoreAPIClient.fetchProjects()
            guard !summaries.isEmpty else {
                projectRefreshErrorMessage = "No Procore projects were returned for this account."
                return
            }
            let syncedProjects = ProjectSyncCoordinator.upsertProjects(summaries, existingProjects: projects, in: modelContext)
            projectRefreshErrorMessage = nil

            if environment.selectedProjectID == nil,
               let storedID = UUID(uuidString: storedSelectedProjectID),
               syncedProjects.contains(where: { $0.localID == storedID }) {
                environment.selectedProjectID = storedID
            }

            _ = saveContext("refresh Procore projects")
        } catch {
            projectRefreshErrorMessage = error.localizedDescription
        }
    }

    private func handleRecordingResult(_ result: RecordingView.Result, project: Project) {
        switch result {
        case .cancel:
            router.showFeed()
        case .saved(let transcript, let durationSeconds, let audioPath, let waveformSamples):
            voiceNoteMessage = nil
            let note = VoiceNote(
                createdBy: environment.currentUser?.displayName ?? "Sam Carter",
                durationSeconds: durationSeconds,
                localAudioPath: audioPath,
                transcript: transcript,
                state: .savedLocally,
                waveformSamples: waveformSamples,
                project: project
            )
            let segment = VoiceSegment(
                segmentIndex: 1,
                durationSeconds: durationSeconds,
                localAudioPath: audioPath,
                transcript: transcript,
                waveformSamples: waveformSamples,
                voiceNote: note
            )

            modelContext.insert(note)
            modelContext.insert(segment)
            note.segments.append(segment)
            project.voiceNotes.append(note)
            if saveContext("save voice note") {
                router.route = .voiceNoteEdit(note)
                Task {
                    await transcribeVoiceNote(note)
                }
            }
        }
    }

    private func transcribeVoiceNote(_ voiceNote: VoiceNote) async {
        voiceNoteMessage = nil
        guard let localAudioPath = voiceNote.localAudioPath, !localAudioPath.isEmpty else {
            voiceNote.state = .savedLocally
            voiceNote.updatedAt = Date()
            voiceNoteMessage = "No saved audio file was found for this note."
            _ = saveContext("skip voice note transcription without audio")
            return
        }

        voiceNote.state = .transcribing
        voiceNote.updatedAt = Date()
        _ = saveContext("mark voice note transcribing")

        do {
            let result = try await environment.transcriptionService.transcribeAudio(at: URL(fileURLWithPath: localAudioPath))
            voiceNote.transcript = result.transcript
            voiceNote.durationSeconds = result.durationSeconds > 0 ? result.durationSeconds : voiceNote.durationSeconds
            voiceNote.state = result.transcript.isEmpty ? .savedLocally : .draft
            voiceNote.updatedAt = Date()
            voiceNoteMessage = result.transcript.isEmpty ? "OpenAI returned an empty transcript. Try recording again closer to the source." : nil
            _ = saveContext("save backend transcription")
        } catch {
            voiceNote.state = .savedLocally
            voiceNote.updatedAt = Date()
            voiceNoteMessage = "Transcription failed: \(error.localizedDescription)"
            _ = saveContext("keep voice note after transcription failure")
        }
    }

    private func handleVoiceNoteEditAction(_ action: VoiceNoteEditView.Action, voiceNote: VoiceNote) {
        switch action {
        case .cancel:
            router.showFeed()
        case .addPhoto(let localURL):
            guard let project = voiceNote.project else { return }
            let attachment = Attachment(
                localFilePath: localURL.path,
                mimeType: "image/jpeg",
                uploadState: .local,
                projectName: project.name,
                uploadedBy: environment.currentUser?.displayName ?? "Sam Carter",
                voiceNote: voiceNote
            )
            modelContext.insert(attachment)
            voiceNote.attachments.append(attachment)
            voiceNote.updatedAt = Date()
            saveContext("attach photo")
        case .continueToReview:
            guard let project = voiceNote.project else { return }
            voiceNoteMessage = nil
            Task {
                let directoryDefaults = await procoreDirectoryDefaults(for: project)
                let context = ProjectExtractionContext(
                    projectName: project.name,
                    projectCode: project.code,
                    defaultRFIManager: directoryDefaults.rfiManager.isEmpty ? project.defaultRFIManager : directoryDefaults.rfiManager
                )
                let extractedFields = (try? await environment.extractionService.extractFields(from: voiceNote.transcript, project: context)) ?? []
                guard RFIContentGate.isReviewable(transcript: voiceNote.transcript, fields: extractedFields) else {
                    voiceNote.state = .savedLocally
                    voiceNote.updatedAt = Date()
                    voiceNoteMessage = "Obli did not find enough RFI detail in this note. Keep it as a voice note or edit the transcript with the issue and question."
                    isNetworkReachable = await environment.networkMonitor.isReachable
                    _ = saveContext("keep non-rfi voice note")
                    return
                }
                let procoreContext = try? await environment.contextService.retrieveContext(for: voiceNote.transcript, project: context)
                let rfi = makeDraftRFI(from: voiceNote, project: project, extractedFields: extractedFields, directoryDefaults: directoryDefaults)
                if let procoreContext {
                    rfi.aiContextSummary = procoreContext.summary
                    rfi.aiContextSource = procoreContext.sourceLabel
                    rfi.aiContextRelatedRecordID = procoreContext.relatedRecordID
                    rfi.aiContextAccepted = false
                }
                modelContext.insert(rfi)
                rfi.fields.forEach(modelContext.insert)
                project.rfis.append(rfi)
                voiceNote.associatedRFILocalID = rfi.localID
                voiceNote.updatedAt = Date()
                if saveContext("save extracted RFI draft") {
                    voiceNoteMessage = nil
                    router.route = .review(rfi)
                }
            }
        }
    }

    private func procoreDirectoryDefaults(for project: Project) async -> ProcoreDirectoryDefaults {
        guard let companyID = project.procoreCompanyID, let projectID = project.procoreProjectID else {
            return ProcoreDirectoryDefaults(rfiManager: project.defaultRFIManager, assignees: "")
        }

        do {
            let people = try await environment.procoreAPIClient.fetchDirectory(companyID: companyID, projectID: projectID)
            return ProcoreDirectoryDefaultResolver.resolve(from: people, fallbackRFIManager: project.defaultRFIManager)
        } catch {
            return ProcoreDirectoryDefaults(rfiManager: project.defaultRFIManager, assignees: "")
        }
    }

    private func handleReviewAction(_ action: ReviewRFIView.Action, rfi: RFI) {
        switch action {
        case .cancel:
            router.showFeed()
        case .saveDraft:
            rfi.status = .draft
            rfi.updatedAt = Date()
            if saveContext("save RFI draft") {
                router.showFeed()
            }
        case .logNoteInstead:
            router.route = .logNote(rfi)
        case .acceptAIContext:
            rfi.aiContextAccepted = true
            rfi.loggedNote = ""
            rfi.updatedAt = Date()
            saveContext("accept AI context")
        case .preview:
            guard rfi.isReadyForSubmit else { return }
            rfi.updatedAt = Date()
            if saveContext("save RFI before preview") {
                router.route = .preview(rfi)
            }
        }
    }

    private func handlePreviewAction(_ action: PreviewRFIView.Action, rfi: RFI) {
        switch action {
        case .backToReview:
            router.route = .review(rfi)
        case .saveDraft:
            rfi.status = .draft
            rfi.updatedAt = Date()
            if saveContext("save RFI draft") {
                router.showFeed()
            }
        case .submit:
            submitPreviewedRFI(rfi)
        }
    }

    private func submitPreviewedRFI(_ rfi: RFI) {
        guard rfi.isReadyForProcoreSubmit else { return }
        guard !submittingRFILocalIDs.contains(rfi.localID) else { return }

        submittingRFILocalIDs.insert(rfi.localID)
        Task {
            defer {
                submittingRFILocalIDs.remove(rfi.localID)
            }

            if let existingJob = createRFIJobs(for: rfi).first {
                switch existingJob.state {
                case .failed:
                    rfi.status = .syncFailed
                case .running:
                    rfi.status = .syncing
                case .succeeded:
                    rfi.status = rfi.procoreNumber == nil ? .readyToSync : .awaitingResponse
                case .queued, .conflict:
                    rfi.status = .readyToSync
                }
                rfi.ballInCourt = rfi.assignees
                rfi.updatedAt = Date()
                if saveContext("reuse queued RFI sync") {
                    router.route = .detail(rfi)
                }
                return
            }

            let request = RFISubmitRequest(
                localID: rfi.localID,
                idempotencyKey: rfi.idempotencyKey,
                subject: rfi.subject,
                question: rfi.question,
                kind: rfi.kind,
                dueDate: rfi.dueDate,
                rfiManager: rfi.rfiManager,
                rfiManagerProcoreID: rfi.rfiManagerProcoreID,
                assignees: rfi.assignees,
                assigneeProcoreIDs: rfi.assigneeProcoreIDs,
                responsibleContractor: rfi.responsibleContractor,
                specification: rfi.specification,
                drawing: rfi.drawing,
                location: rfi.location,
                costCode: rfi.costCode,
                costImpact: rfi.costImpact,
                scheduleImpact: rfi.scheduleImpact,
                projectID: rfi.project?.procoreProjectID,
                companyID: rfi.project?.procoreCompanyID,
                attachmentLocalIDs: rfi.attachments.map(\.localID),
                acceptedAIContextRelatedRecordID: rfi.aiContextAccepted ? rfi.aiContextRelatedRecordID : nil,
                loggedNote: rfi.loggedNote.isEmpty ? nil : rfi.loggedNote
            )

            do {
                let draft = try await environment.syncService.enqueueCreateRFI(request)
                rfi.status = .readyToSync
                rfi.ballInCourt = rfi.assignees
                rfi.submittedAt = Date()
                rfi.updatedAt = Date()
                let job = SyncJob(
                    operation: draft.operation,
                    entityLocalID: draft.entityLocalID,
                    idempotencyKey: draft.idempotencyKey,
                    payloadSummary: syncPayloadSummary(for: rfi)
                )
                modelContext.insert(job)
                for attachment in rfi.attachments where attachment.uploadState != .uploaded {
                    attachment.uploadState = .readyToUpload
                    let attachmentJob = SyncJob(
                        operation: .uploadAttachment,
                        entityLocalID: attachment.localID,
                        idempotencyKey: "\(rfi.idempotencyKey)-attachment-\(attachment.localID.uuidString)",
                        payloadSummary: "Upload \(URL(fileURLWithPath: attachment.localFilePath).lastPathComponent)"
                    )
                    modelContext.insert(attachmentJob)
                }
                let statusJob = SyncJob(
                    operation: .fetchStatus,
                    entityLocalID: rfi.localID,
                    idempotencyKey: "\(rfi.idempotencyKey)-status",
                    payloadSummary: "Fetch Procore status for \(rfi.subject)"
                )
                modelContext.insert(statusJob)
                if saveContext("queue RFI sync") {
                    router.route = .detail(rfi)
                    await refreshNetworkState()
                    await syncCreateRFIJob(job)
                    if rfi.procoreID != nil || rfi.procoreNumber != nil {
                        await syncQueueProcessor.syncRFIStatusJob(statusJob, rfis: rfis, isNetworkReachable: isNetworkReachable)
                    }
                }
            } catch {
                rfi.status = .syncFailed
                rfi.updatedAt = Date()
                let job = SyncJob(
                    operation: .createRFI,
                    entityLocalID: rfi.localID,
                    idempotencyKey: rfi.idempotencyKey,
                    payloadSummary: "Create \(rfi.subject)",
                    lastError: error.localizedDescription,
                    state: .failed
                )
                modelContext.insert(job)
                saveContext("record sync failure")
            }
        }
    }

    private func handleDetailAction(_ action: RFIDetailView.Action, rfi: RFI) {
        switch action {
        case .retrySync:
            Task {
                await refreshNetworkState()
                if let job = actionableSyncJob(for: rfi) {
                    await syncJob(job)
                }
            }
        case .logNote:
            noteReturnRoute = .detail(rfi)
            router.route = .logNote(rfi)
        case .refreshStatus:
            Task {
                await refreshNetworkState()
                let job = statusJob(for: rfi)
                await syncQueueProcessor.syncRFIStatusJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
            }
        case .markClosed:
            rfi.status = .closed
            rfi.updatedAt = Date()
            saveContext("mark RFI closed")
        }
    }

    private func syncJob(_ job: SyncJob) async {
        if job.operation == .fetchStatus {
            await syncQueueProcessor.syncRFIStatusJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
        } else if job.operation == .uploadAttachment {
            await syncQueueProcessor.syncAttachmentJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
        } else if job.operation == .logRFINote {
            await syncRFINoteJob(job)
        } else {
            await syncCreateRFIJob(job)
        }
    }

    private func statusJob(for rfi: RFI) -> SyncJob {
        if let existingJob = syncJobs(for: rfi).first(where: { $0.operation == .fetchStatus && ($0.state == .queued || $0.state == .failed) }) {
            return existingJob
        }

        let job = SyncJob(
            operation: .fetchStatus,
            entityLocalID: rfi.localID,
            idempotencyKey: "\(rfi.idempotencyKey)-status-\(UUID().uuidString)",
            payloadSummary: "Fetch Procore status for \(rfi.procoreNumber ?? rfi.subject)"
        )
        modelContext.insert(job)
        _ = saveContext("queue RFI status sync")
        return job
    }

    private func queueRFINoteSync(for rfi: RFI) {
        guard !rfi.loggedNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard !syncJobs(for: rfi).contains(where: { $0.operation == .logRFINote && ($0.state == .queued || $0.state == .running) }) else { return }

        let job = SyncJob(
            operation: .logRFINote,
            entityLocalID: rfi.localID,
            idempotencyKey: UUID().uuidString,
            payloadSummary: "Sync RFI note"
        )
        modelContext.insert(job)
        if saveContext("queue RFI note sync") {
            Task {
                await refreshNetworkState()
                await syncRFINoteJob(job)
            }
        }
    }

    private func makeDraftRFI(
        from voiceNote: VoiceNote,
        project: Project,
        extractedFields: [ExtractedRFIField],
        directoryDefaults: ProcoreDirectoryDefaults = ProcoreDirectoryDefaults()
    ) -> RFI {
        func fieldValue(_ key: String, fallback: String = "") -> String {
            let value = extractedFields.first { $0.key == key }?.value ?? ""
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : value
        }

        let rfiManager = fieldValue("rfiManager", fallback: directoryDefaults.rfiManager)
        let assignees = fieldValue("assignees", fallback: directoryDefaults.assignees)
        let rfiManagerProcoreID = rfiManager == directoryDefaults.rfiManager ? directoryDefaults.rfiManagerID : nil
        let assigneeProcoreIDs = assignees == directoryDefaults.assignees ? directoryDefaults.assigneeIDs : []

        let rfi = RFI(
            subject: fieldValue("subject", fallback: "Rebar conflict at north stair landing"),
            question: fieldValue("question", fallback: "Please confirm whether the rebar or embed plate should be adjusted before the pour."),
            status: .draft,
            dueDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            rfiManager: rfiManager,
            rfiManagerProcoreID: rfiManagerProcoreID,
            assignees: assignees,
            assigneeProcoreIDs: assigneeProcoreIDs,
            responsibleContractor: fieldValue("responsibleContractor"),
            specification: fieldValue("specification"),
            drawing: fieldValue("drawing"),
            location: fieldValue("location"),
            costImpact: fieldValue("costImpact"),
            scheduleImpact: fieldValue("scheduleImpact"),
            project: project,
            attachments: voiceNote.attachments
        )

        var fields = extractedFields.map { field in
            RFIField(
                key: field.key,
                label: field.label,
                value: field.value,
                source: field.source,
                confidence: field.confidence,
                isRequired: field.isRequired,
                rfi: rfi
            )
        }

        let representedKeys = Set(fields.map(\.key))
        let requiredFallbacks: [(String, String, String)] = [
            ("subject", "Subject", rfi.subject),
            ("question", "Question", rfi.question),
            ("dueDate", "Due date", "3 days"),
            ("rfiManager", "RFI manager", rfi.rfiManager),
            ("assignees", "Assignees", rfi.assignees),
        ]

        for fallback in requiredFallbacks where !representedKeys.contains(fallback.0) {
            fields.append(
                RFIField(
                    key: fallback.0,
                    label: fallback.1,
                    value: fallback.2,
                    source: requiredFallbackSource(for: fallback.0, value: fallback.2, directoryDefaults: directoryDefaults),
                    confidence: fallback.2.isEmpty ? 0 : 0.72,
                    isRequired: true,
                    rfi: rfi
                )
            )
        }

        rfi.fields = fields
        voiceNote.attachments.forEach { $0.rfi = rfi }
        return rfi
    }

    private func requiredFallbackSource(
        for key: String,
        value: String,
        directoryDefaults: ProcoreDirectoryDefaults
    ) -> RFIFieldSource {
        guard !value.isEmpty else { return .required }
        if key == "rfiManager", value == directoryDefaults.rfiManager {
            return .procore
        }
        if key == "assignees", value == directoryDefaults.assignees {
            return .procore
        }
        return .obli
    }

    private func syncPayloadSummary(for rfi: RFI) -> String {
        var parts = ["Create \(rfi.subject)"]
        if !rfi.attachments.isEmpty {
            parts.append("\(rfi.attachments.count) attachment\(rfi.attachments.count == 1 ? "" : "s")")
        }
        if rfi.aiContextAccepted, let relatedRecordID = rfi.aiContextRelatedRecordID {
            parts.append("AI context \(relatedRecordID)")
        }
        if !rfi.loggedNote.isEmpty {
            parts.append("logged note")
        }
        return parts.joined(separator: " · ")
    }

    private var persistenceErrorBinding: Binding<Bool> {
        Binding {
            persistenceErrorMessage != nil
        } set: { isPresented in
            if !isPresented {
                persistenceErrorMessage = nil
            }
        }
    }

    private func logRuntimeMode() {
        #if DEBUG
        print("Obli runtime: backendEnabled=\(environment.config.backendEnabled), procoreEnabled=\(environment.config.procoreEnabled), apiBaseURL=\(environment.config.apiBaseURL.absoluteString)")
        #endif
    }

    @discardableResult
    private func saveContext(_ action: String) -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            persistenceErrorMessage = "Obli could not \(action). \(error.localizedDescription)"
            return false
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
