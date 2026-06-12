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
                    LoginView { user in
                        handleSignedInUser(user)
                    }
                case .projectPicker:
                    ProjectPickerView(projects: projects) { project in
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
                    VoiceNoteEditView(voiceNote: voiceNote, attachmentStore: environment.attachmentStore) { action in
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
                    SettingsView(user: environment.currentUser) {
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
            SeedData.ensureSeeded(in: modelContext, existingProjectCount: projects.count)
            restoreSessionIfPossible()
            await refreshNetworkState()
            await drainSyncQueueIfReachable()
            await observeNetworkReachability()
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
        await syncQueueProcessor.syncCreateRFIJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
    }

    private func syncRFINoteJob(_ job: SyncJob) async {
        await syncQueueProcessor.syncRFINoteJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
    }

    private func handleFeedAction(_ action: ProjectFeedView.Action, project: Project) {
        switch action {
        case .startRecording:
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

    private func handleSignedInUser(_ user: UserAccount) {
        if let existingUser = userAccounts.first(where: { $0.email == user.email }) {
            existingUser.displayName = user.displayName
            existingUser.procoreUserID = user.procoreUserID
            existingUser.procoreCompanyID = user.procoreCompanyID
            existingUser.updatedAt = Date()
            environment.currentUser = existingUser
        } else {
            modelContext.insert(user)
            environment.currentUser = user
        }

        if saveContext("save signed-in user") {
            router.showProjectPicker()
        }
    }

    private func restoreSessionIfPossible() {
        if environment.currentUser == nil {
            environment.currentUser = userAccounts.first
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

    private func handleRecordingResult(_ result: RecordingView.Result, project: Project) {
        switch result {
        case .cancel:
            router.showFeed()
        case .saved(let transcript, let durationSeconds, let audioPath):
            let note = VoiceNote(
                createdBy: environment.currentUser?.displayName ?? "Sam Carter",
                durationSeconds: durationSeconds,
                localAudioPath: audioPath,
                transcript: transcript,
                state: .savedLocally,
                project: project
            )
            let segment = VoiceSegment(
                segmentIndex: 1,
                durationSeconds: durationSeconds,
                localAudioPath: audioPath,
                transcript: transcript,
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
        guard let localAudioPath = voiceNote.localAudioPath, !localAudioPath.isEmpty else {
            voiceNote.state = .savedLocally
            voiceNote.updatedAt = Date()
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
            _ = saveContext("save backend transcription")
        } catch {
            voiceNote.state = .savedLocally
            voiceNote.updatedAt = Date()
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
            Task {
                let context = ProjectExtractionContext(
                    projectName: project.name,
                    projectCode: project.code,
                    defaultRFIManager: project.defaultRFIManager
                )
                let extractedFields = (try? await environment.extractionService.extractFields(from: voiceNote.transcript, project: context)) ?? []
                let procoreContext = try? await environment.contextService.retrieveContext(for: voiceNote.transcript, project: context)
                let rfi = makeDraftRFI(from: voiceNote, project: project, extractedFields: extractedFields)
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
                    router.route = .review(rfi)
                }
            }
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
                assignees: rfi.assignees,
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
                if saveContext("queue RFI sync") {
                    router.route = .detail(rfi)
                    await refreshNetworkState()
                    await syncCreateRFIJob(job)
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
                if let job = syncJobs(for: rfi).first {
                    if job.operation == .fetchStatus {
                        await syncQueueProcessor.syncRFIStatusJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
                    } else if job.operation == .logRFINote {
                        await syncRFINoteJob(job)
                    } else {
                        await syncCreateRFIJob(job)
                    }
                }
            }
        case .logNote:
            noteReturnRoute = .detail(rfi)
            router.route = .logNote(rfi)
        case .markResponded:
            guard rfi.status == .awaitingResponse || rfi.status == .synced else { return }
            rfi.status = .responded
            rfi.responseText = rfi.responseText.isEmpty ? "Proceed by adjusting the rebar around the embed plate per S-204 Rev 3. Notify the structural engineer before the pour if field dimensions differ." : rfi.responseText
            rfi.responseAuthor = rfi.responseAuthor.isEmpty ? "Elena Voss · Structural engineer" : rfi.responseAuthor
            rfi.respondedAt = Date()
            rfi.updatedAt = Date()
            saveContext("mark RFI response received")
        case .markClosed:
            rfi.status = .closed
            rfi.updatedAt = Date()
            saveContext("mark RFI closed")
        }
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

    private func makeDraftRFI(from voiceNote: VoiceNote, project: Project, extractedFields: [ExtractedRFIField]) -> RFI {
        func fieldValue(_ key: String, fallback: String = "") -> String {
            extractedFields.first { $0.key == key }?.value ?? fallback
        }

        let rfi = RFI(
            subject: fieldValue("subject", fallback: "Rebar conflict at north stair landing"),
            question: fieldValue("question", fallback: "Please confirm whether the rebar or embed plate should be adjusted before the pour."),
            status: .draft,
            dueDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            rfiManager: fieldValue("rfiManager"),
            assignees: fieldValue("assignees", fallback: "Elena Voss"),
            responsibleContractor: fieldValue("responsibleContractor", fallback: "Northline Concrete"),
            specification: fieldValue("specification", fallback: "03 30 00"),
            drawing: fieldValue("drawing", fallback: "S-204 Rev 3"),
            location: fieldValue("location", fallback: "Grid C4 / L2"),
            costImpact: fieldValue("costImpact", fallback: "Unknown"),
            scheduleImpact: fieldValue("scheduleImpact", fallback: "Potential pour delay"),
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
                    source: fallback.2.isEmpty ? .required : .obli,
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
