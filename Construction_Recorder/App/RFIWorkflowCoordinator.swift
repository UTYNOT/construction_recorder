import Foundation
import SwiftData
import SwiftUI

/// Owns the RFI workflow — every action handler, the sync orchestration, auth/
/// session, transcription, and the transient UI state that used to live on
/// `AppRootView`. Pulling this out of the view turns a ~1,100-line god-view into
/// a thin renderer and makes the workflow independently testable.
///
/// Design notes (why it's shaped this way):
/// - `@MainActor` so all model mutation + state updates stay on the main context
///   (no actor hops, no `Sendable` gymnastics with SwiftData models).
/// - It reuses the view's `ModelContext` (bound once in `.task`) rather than
///   creating its own — a second context would desync from the view's `@Query`
///   instances and break mutation visibility.
/// - The view keeps `@Query` for *rendering*; the coordinator does its own
///   `FetchDescriptor` reads for *logic*, so the two don't have to thread arrays
///   through every call.
@Observable
@MainActor
final class RFIWorkflowCoordinator {
    @ObservationIgnored let environment: AppEnvironment
    @ObservationIgnored let router: AppRouter
    @ObservationIgnored var modelContext: ModelContext!

    // Transient UI state (single source of truth — the view observes these).
    var persistenceErrorMessage: String?
    var isNetworkReachable = true
    var submittingRFILocalIDs: Set<UUID> = []
    var cameFromDetailForNote = false
    var projectRefreshErrorMessage: String?
    var voiceNoteMessage: String?
    var feedTab: ProjectFeedView.Tab = .record
    var settingsManagers: [DirectoryPerson] = []
    var settingsAssignees: [DirectoryPerson] = []
    var isEditingRFI = false

    private let selectedProjectDefaultsKey = "obli.selectedProjectID"

    init(environment: AppEnvironment = .live, router: AppRouter = AppRouter()) {
        self.environment = environment
        self.router = router
    }

    // Persisted project selection. Moved off @AppStorage so all session-restore
    // logic lives here; the key string is unchanged so existing installs keep it.
    private var storedSelectedProjectID: String {
        get { UserDefaults.standard.string(forKey: selectedProjectDefaultsKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: selectedProjectDefaultsKey) }
    }

    // MARK: - Lifecycle

    func bind(modelContext: ModelContext) {
        guard self.modelContext == nil else { return }
        self.modelContext = modelContext
    }

    func bootstrap() async {
        logRuntimeMode()
        SeedData.ensureSeeded(
            in: modelContext,
            existingProjectCount: allProjects().count,
            includeDemoRecords: !environment.config.backendEnabled,
            seedProject: !environment.config.procoreEnabled
        )
        SeedData.removeDemoRecordsIfNeeded(
            in: modelContext,
            backendModeEnabled: environment.config.backendEnabled,
            removeSeedProjects: environment.config.procoreEnabled
        )
        await restoreSessionIfPossible()
        await refreshNetworkState()
        await drainSyncQueueIfReachable()
        await observeNetworkReachability()
    }

    func completeProcoreOAuth(callbackURL: URL) async {
        environment.authConnectionState = .connecting
        do {
            let session = try await environment.authService.completeProcoreOAuth(callbackURL: callbackURL)
            handleSignedInSession(session)
        } catch {
            handleAuthFailed(error.localizedDescription)
        }
    }

    // MARK: - SwiftData fetch helpers (logic reads; rendering stays on @Query)

    private func allProjects() -> [Project] { (try? modelContext.fetch(FetchDescriptor<Project>())) ?? [] }
    private func allRFIs() -> [RFI] { (try? modelContext.fetch(FetchDescriptor<RFI>())) ?? [] }
    private func allVoiceNotes() -> [VoiceNote] { (try? modelContext.fetch(FetchDescriptor<VoiceNote>())) ?? [] }
    private func allSyncJobs() -> [SyncJob] { (try? modelContext.fetch(FetchDescriptor<SyncJob>())) ?? [] }
    private func allUserAccounts() -> [UserAccount] { (try? modelContext.fetch(FetchDescriptor<UserAccount>())) ?? [] }

    func selectedProject() -> Project? {
        let projects = allProjects()
        if let selectedProjectID = environment.selectedProjectID {
            return projects.first { $0.localID == selectedProjectID }
        }
        return projects.first
    }

    func selectProject(_ project: Project) {
        environment.selectedProjectID = project.localID
        storedSelectedProjectID = project.localID.uuidString
        router.showFeed()
    }

    private func syncJobs(for rfi: RFI) -> [SyncJob] {
        allSyncJobs()
            .filter { $0.entityLocalID == rfi.localID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    private func createRFIJobs(for rfi: RFI) -> [SyncJob] {
        syncJobs(for: rfi).filter { $0.operation == .createRFI }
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

    // MARK: - Network + sync orchestration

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
        SyncQueueProcessor(procoreAPIClient: environment.procoreAPIClient) { [weak self] action in
            self?.saveContext(action) ?? false
        }
    }

    private func drainSyncQueueIfReachable() async {
        await syncQueueProcessor.drainCreateRFIQueue(jobs: allSyncJobs(), rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
    }

    private func syncCreateRFIJob(_ job: SyncJob) async {
        await syncQueueProcessor.syncCreateRFIJob(job, jobs: allSyncJobs(), rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
    }

    private func syncRFINoteJob(_ job: SyncJob) async {
        await syncQueueProcessor.syncRFINoteJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
    }

    private func syncJob(_ job: SyncJob) async {
        if job.operation == .fetchStatus {
            await syncQueueProcessor.syncRFIStatusJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
        } else if job.operation == .uploadAttachment {
            await syncQueueProcessor.syncAttachmentJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
        } else if job.operation == .logRFINote {
            await syncRFINoteJob(job)
        } else if job.operation == .updateRFI {
            await syncQueueProcessor.syncUpdateRFIJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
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

    /// Queues + drains uploads for any RFI photos not yet on Procore. Used by the
    /// edit path (the create path inlines its own queueing).
    private func uploadPendingAttachments(for rfi: RFI) async {
        for attachment in rfi.attachments where attachment.uploadState != .uploaded {
            let key = "\(rfi.idempotencyKey)-attachment-\(attachment.localID.uuidString)"
            if allSyncJobs().contains(where: { $0.idempotencyKey == key && $0.state == .succeeded }) { continue }
            attachment.uploadState = .readyToUpload
            let job = SyncJob(
                operation: .uploadAttachment,
                entityLocalID: attachment.localID,
                idempotencyKey: key,
                payloadSummary: "Upload \(URL(fileURLWithPath: attachment.localFilePath).lastPathComponent)"
            )
            modelContext.insert(job)
            _ = saveContext("queue attachment upload")
            await syncQueueProcessor.syncAttachmentJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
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

    // MARK: - Feed

    func handleFeedAction(_ action: ProjectFeedView.Action, project: Project) {
        switch action {
        case .recordingCaptured(let capture):
            voiceNoteMessage = nil
            handleRecordingResult(
                .saved(
                    transcript: capture.transcript,
                    durationSeconds: capture.durationSeconds,
                    audioPath: capture.audioPath,
                    waveformSamples: capture.waveformSamples
                ),
                project: project
            )
        case .openRFI(let rfi):
            if rfi.status == .draft {
                router.push(.review(rfi))
                Task { await loadSettingsPeople(for: project) }
            } else {
                router.push(.detail(rfi))
            }
        case .openVoiceNote(let voiceNote):
            router.push(.voiceNoteEdit(voiceNote))
        case .deleteVoiceNote(let voiceNote):
            deleteVoiceNote(voiceNote)
        case .deleteRFI(let rfi):
            deleteRFI(rfi)
        case .openSettings:
            router.push(.settings)
            Task { await loadSettingsPeople(for: project) }
        case .changeProject:
            router.showProjectPicker()
        }
    }

    /// Deletes a recording and its audio (independent of any RFI it created).
    private func deleteVoiceNote(_ voiceNote: VoiceNote) {
        let audioPaths = ([voiceNote.localAudioPath] + voiceNote.segments.map(\.localAudioPath)).compactMap { $0 }
        for path in audioPaths where !path.isEmpty {
            try? FileManager.default.removeItem(atPath: path)
        }
        voiceNote.segments.forEach(modelContext.delete)
        modelContext.delete(voiceNote)
        saveContext("delete recording")
    }

    /// Removes a photo from its note/RFI and deletes the local file. Pre-submit
    /// this fully discards it; if it was already uploaded, the Procore copy stays
    /// (we only drop the local reference) — there's no Procore un-attach here.
    private func deleteAttachment(_ attachment: Attachment) {
        let path = attachment.localFilePath
        let thumb = attachment.thumbnailPath
        attachment.voiceNote?.updatedAt = Date()
        attachment.rfi?.updatedAt = Date()
        modelContext.delete(attachment)
        if saveContext("delete attachment") {
            if !path.isEmpty { try? FileManager.default.removeItem(atPath: path) }
            if let thumb, !thumb.isEmpty { try? FileManager.default.removeItem(atPath: thumb) }
        }
    }

    /// Deletes an RFI and its local fields/sync jobs (independent of its recording).
    private func deleteRFI(_ rfi: RFI) {
        rfi.fields.forEach(modelContext.delete)
        allSyncJobs().filter { $0.entityLocalID == rfi.localID }.forEach(modelContext.delete)
        for note in allVoiceNotes() where note.associatedRFILocalID == rfi.localID {
            note.associatedRFILocalID = nil
            note.updatedAt = Date()
        }
        modelContext.delete(rfi)
        saveContext("delete RFI")
    }

    // MARK: - Auth / session / projects

    func handleOAuthStarted(_ start: ProcoreOAuthStart) {
        environment.authConnectionState = .connecting
        _ = start.state
    }

    func handleSignedInSession(_ session: AuthSession) {
        upsertSignedInUser(session)
        environment.authConnectionState = session.isProcoreConnected ? .connected : .disconnected
        environment.authSessionExpiresAt = session.expiresAt
        if saveContext("save signed-in user") {
            Task { await refreshProcoreProjects() }
            router.showProjectPicker()
        }
    }

    func handleAuthFailed(_ message: String) {
        environment.authConnectionState = .failed(message)
        if let currentUser = environment.currentUser {
            currentUser.lastAuthError = message
            currentUser.procoreConnectionState = "Login error"
            currentUser.updatedAt = Date()
            _ = saveContext("save auth failure")
        }
    }

    func signOut() {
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

    private func upsertSignedInUser(_ session: AuthSession) {
        let signedInUser = session.user
        if let existingUser = allUserAccounts().first(where: { $0.email == signedInUser.email }) {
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
            } else {
                environment.authConnectionState = .signedOut
                router.route = .login
                return
            }
        } catch {
            handleAuthFailed(error.localizedDescription)
            environment.authConnectionState = .expired
            router.route = .login
            return
        }

        restoreSelectedProjectFromDefaults()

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
                environment.currentUser = allUserAccounts().first
            }
        } catch {
            environment.currentUser = allUserAccounts().first
        }

        restoreSelectedProjectFromDefaults()

        if environment.selectedProjectID != nil {
            router.showFeed()
        } else {
            router.showProjectPicker()
        }
    }

    private func restoreSelectedProjectFromDefaults() {
        if environment.selectedProjectID == nil,
           let storedID = UUID(uuidString: storedSelectedProjectID),
           allProjects().contains(where: { $0.localID == storedID }) {
            environment.selectedProjectID = storedID
        }
    }

    private func refreshProcoreProjects() async {
        guard environment.authConnectionState == .connected else { return }
        do {
            let summaries = try await environment.procoreAPIClient.fetchProjects()
            guard !summaries.isEmpty else {
                projectRefreshErrorMessage = "No Procore projects found for this account yet."
                return
            }
            let syncedProjects = ProjectSyncCoordinator.upsertProjects(summaries, existingProjects: allProjects(), in: modelContext, pruneMissing: true)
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

    // MARK: - Recording / transcription

    func handleRecordingResult(_ result: RecordingView.Result, project: Project) {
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
                router.push(.voiceNoteEdit(note))
                Task { await transcribeVoiceNote(note) }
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

    func handleRecordMoreResult(_ result: RecordingView.Result, voiceNote: VoiceNote) {
        switch result {
        case .cancel:
            router.back()
        case .saved(let transcript, let durationSeconds, let audioPath, let waveformSamples):
            voiceNoteMessage = nil
            let nextIndex = (voiceNote.segments.map(\.segmentIndex).max() ?? 0) + 1
            let segment = VoiceSegment(
                segmentIndex: nextIndex,
                durationSeconds: durationSeconds,
                localAudioPath: audioPath,
                transcript: transcript,
                waveformSamples: waveformSamples,
                voiceNote: voiceNote
            )
            modelContext.insert(segment)
            voiceNote.segments.append(segment)
            voiceNote.durationSeconds += durationSeconds
            voiceNote.updatedAt = Date()
            if saveContext("append voice segment") {
                router.back()
                Task { await transcribeAppendedSegment(segment, in: voiceNote) }
            }
        }
    }

    /// Transcribes a newly appended take and appends its text to the note's
    /// existing transcript (the note holds the authoritative transcript).
    private func transcribeAppendedSegment(_ segment: VoiceSegment, in voiceNote: VoiceNote) async {
        voiceNoteMessage = nil
        guard let audioPath = segment.localAudioPath, !audioPath.isEmpty else {
            voiceNoteMessage = "No saved audio file was found for the new take."
            return
        }

        let existingTranscript = voiceNote.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        voiceNote.state = .transcribing
        voiceNote.updatedAt = Date()
        _ = saveContext("mark appended segment transcribing")

        do {
            let result = try await environment.transcriptionService.transcribeAudio(at: URL(fileURLWithPath: audioPath))
            let newText = result.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            segment.transcript = result.transcript
            voiceNote.transcript = [existingTranscript, newText].filter { !$0.isEmpty }.joined(separator: " ")
            voiceNote.state = voiceNote.transcript.isEmpty ? .savedLocally : .draft
            voiceNote.updatedAt = Date()
            voiceNoteMessage = newText.isEmpty ? "OpenAI returned an empty transcript for the new take. Try again closer to the source." : nil
            _ = saveContext("append backend transcription")
        } catch {
            voiceNote.state = existingTranscript.isEmpty ? .savedLocally : .draft
            voiceNote.updatedAt = Date()
            voiceNoteMessage = "Transcription failed for the new take: \(error.localizedDescription)"
            _ = saveContext("keep note after appended transcription failure")
        }
    }

    // MARK: - Voice note edit

    func handleVoiceNoteEditAction(_ action: VoiceNoteEditView.Action, voiceNote: VoiceNote) {
        switch action {
        case .cancel:
            router.back()
        case .retryTranscription:
            Task {
                voiceNoteMessage = nil
                await refreshNetworkState()
                await transcribeVoiceNote(voiceNote)
            }
        case .recordMore:
            router.push(.recordMore(voiceNote))
        case .transcriptEdited:
            if voiceNoteMessage?.hasPrefix("Obli did not find enough RFI detail") == true {
                voiceNoteMessage = nil
            }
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
        case .replacePhoto(let attachmentID, let localURL):
            guard let attachment = voiceNote.attachments.first(where: { $0.localID == attachmentID }) else { return }
            let oldPath = attachment.localFilePath
            attachment.localFilePath = localURL.path
            attachment.thumbnailPath = nil
            attachment.uploadState = .local
            attachment.procoreAttachmentID = nil
            voiceNote.updatedAt = Date()
            if saveContext("replace photo with markup"), oldPath != localURL.path {
                try? FileManager.default.removeItem(atPath: oldPath)
            }
        case .deleteAttachment(let attachment):
            deleteAttachment(attachment)
        case .continueToReview:
            guard let project = voiceNote.project else { return }
            voiceNoteMessage = nil
            Task {
                await loadSettingsPeople(for: project)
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
                let procoreContext = environment.config.procoreEnabled
                    ? (try? await environment.contextService.retrieveContext(for: voiceNote.transcript, project: context))
                    : nil

                // One note → one RFI. Replace an existing draft; open a submitted one.
                if let linked = allRFIs().first(where: { $0.localID == voiceNote.associatedRFILocalID }) {
                    if linked.status == .draft {
                        linked.fields.forEach(modelContext.delete)
                        allSyncJobs().filter { $0.entityLocalID == linked.localID }.forEach(modelContext.delete)
                        modelContext.delete(linked)
                    } else {
                        voiceNoteMessage = nil
                        router.push(.detail(linked))
                        return
                    }
                }

                let rfi = RFIDraftFactory.makeDraftRFI(from: voiceNote, project: project, extractedFields: extractedFields, directoryDefaults: directoryDefaults)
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
                    router.push(.review(rfi))
                }
            }
        }
    }

    /// Loads the live Procore people that power the Settings default-pickers.
    func loadSettingsPeople(for project: Project) async {
        guard let companyID = project.procoreCompanyID, let projectID = project.procoreProjectID else {
            settingsManagers = []
            settingsAssignees = []
            return
        }
        settingsManagers = (try? await environment.procoreAPIClient.fetchRFIManagers(companyID: companyID, projectID: projectID)) ?? []
        settingsAssignees = (try? await environment.procoreAPIClient.fetchDirectory(companyID: companyID, projectID: projectID)) ?? []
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

    // MARK: - Review / preview / submit

    func handleReviewAction(_ action: ReviewRFIView.Action, rfi: RFI) {
        switch action {
        case .cancel:
            isEditingRFI = false
            router.back()
        case .saveChanges:
            isEditingRFI = false
            rfi.updatedAt = Date()
            if saveContext("save RFI edits") {
                router.back()
                Task {
                    await refreshNetworkState()
                    let updateJob = SyncJob(
                        operation: .updateRFI,
                        entityLocalID: rfi.localID,
                        idempotencyKey: "\(rfi.idempotencyKey)-update-\(UUID().uuidString)",
                        payloadSummary: "Update \(rfi.subject)"
                    )
                    modelContext.insert(updateJob)
                    _ = saveContext("queue RFI update")
                    await syncQueueProcessor.syncUpdateRFIJob(updateJob, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
                    // Photos added/changed during edit also need to reach Procore —
                    // the create path queues these, but edits didn't until now.
                    if rfi.procoreID != nil || rfi.procoreNumber != nil {
                        await uploadPendingAttachments(for: rfi)
                    }
                    let refreshJob = statusJob(for: rfi)
                    await syncQueueProcessor.syncRFIStatusJob(refreshJob, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
                }
            }
        case .saveDraft:
            rfi.status = .draft
            rfi.updatedAt = Date()
            if saveContext("save RFI draft") {
                router.showFeed()
            }
        case .logNoteInstead:
            cameFromDetailForNote = false
            router.push(.logNote(rfi))
        case .acceptAIContext:
            rfi.aiContextAccepted = true
            rfi.loggedNote = ""
            rfi.updatedAt = Date()
            saveContext("accept AI context")
        case .preview:
            guard rfi.isReadyForSubmit else { return }
            rfi.updatedAt = Date()
            if saveContext("save RFI before preview") {
                router.push(.preview(rfi))
            }
        case .addAttachment(let url):
            guard let project = rfi.project else { return }
            // Evidence added during review attaches straight to the RFI (not the
            // recording) — the inverse relationship keeps it consistent.
            let attachment = Attachment(
                localFilePath: url.path,
                mimeType: "image/jpeg",
                uploadState: .local,
                projectName: project.name,
                uploadedBy: environment.currentUser?.displayName ?? "Sam Carter",
                rfi: rfi
            )
            modelContext.insert(attachment)
            rfi.updatedAt = Date()
            saveContext("attach photo to RFI")
        case .replaceAttachment(let attachmentID, let url):
            guard let attachment = rfi.attachments.first(where: { $0.localID == attachmentID }) else { return }
            let oldPath = attachment.localFilePath
            attachment.localFilePath = url.path
            attachment.thumbnailPath = nil
            attachment.uploadState = .local
            attachment.procoreAttachmentID = nil
            rfi.updatedAt = Date()
            if saveContext("replace RFI photo"), oldPath != url.path {
                try? FileManager.default.removeItem(atPath: oldPath)
            }
        case .deleteAttachment(let attachment):
            deleteAttachment(attachment)
        }
    }

    func handlePreviewAction(_ action: PreviewRFIView.Action, rfi: RFI) {
        switch action {
        case .backToReview:
            router.back()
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
            defer { submittingRFILocalIDs.remove(rfi.localID) }

            if let existingJob = createRFIJobs(for: rfi).first {
                switch existingJob.state {
                case .failed: rfi.status = .syncFailed
                case .running: rfi.status = .syncing
                case .succeeded: rfi.status = rfi.procoreNumber == nil ? .readyToSync : .awaitingResponse
                case .queued, .conflict: rfi.status = .readyToSync
                }
                rfi.ballInCourt = rfi.assignees
                rfi.updatedAt = Date()
                if saveContext("reuse queued RFI sync") {
                    router.reset(to: .detail(rfi), history: [.feed])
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
                isPrivate: rfi.isPrivate,
                reference: rfi.reference,
                rfiStage: rfi.rfiStage,
                numberPrefix: rfi.project?.rfiNumberPrefix ?? "",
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
                    router.reset(to: .detail(rfi), history: [.feed])
                    await refreshNetworkState()
                    await syncCreateRFIJob(job)
                    if rfi.procoreID != nil || rfi.procoreNumber != nil {
                        await syncQueueProcessor.syncRFIStatusJob(statusJob, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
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

    // MARK: - Detail

    func handleDetailAction(_ action: RFIDetailView.Action, rfi: RFI) {
        switch action {
        case .retrySync:
            Task {
                await refreshNetworkState()
                if let job = actionableSyncJob(for: rfi) {
                    await syncJob(job)
                }
            }
        case .reopen:
            rfi.status = rfi.responseText.isEmpty ? .awaitingResponse : .responded
            rfi.updatedAt = Date()
            saveContext("reopen RFI")
        case .editRFI:
            isEditingRFI = true
            router.push(.review(rfi))
            if let project = rfi.project {
                Task { await loadSettingsPeople(for: project) }
            }
        case .addComment(let text):
            rfi.loggedNote = text
            rfi.updatedAt = Date()
            if saveContext("add RFI comment") {
                queueRFINoteSync(for: rfi)
                Task {
                    await refreshNetworkState()
                    let job = statusJob(for: rfi)
                    await syncQueueProcessor.syncRFIStatusJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
                }
            }
        case .logNote:
            cameFromDetailForNote = true
            router.push(.logNote(rfi))
        case .refreshStatus:
            Task {
                await refreshNetworkState()
                let job = statusJob(for: rfi)
                await syncQueueProcessor.syncRFIStatusJob(job, rfis: allRFIs(), isNetworkReachable: isNetworkReachable)
            }
        case .markClosed:
            rfi.status = .closed
            rfi.updatedAt = Date()
            saveContext("mark RFI closed")
        }
    }

    /// Fetches an office response attachment to a local file (via the backend
    /// proxy) for QuickLook. Returns nil if Procore IDs are missing or it fails.
    func downloadResponseAttachment(_ attachment: RFIResponseAttachment, for rfi: RFI) async -> URL? {
        guard let project = rfi.project,
              let companyID = project.procoreCompanyID,
              let projectID = project.procoreProjectID,
              let rfiID = rfi.procoreID else {
            return nil
        }
        return try? await environment.procoreAPIClient.downloadRFIAttachment(
            companyID: companyID,
            projectID: projectID,
            rfiID: rfiID,
            attachmentID: attachment.id,
            filename: attachment.filename
        )
    }

    // MARK: - Log note (the inline .logNote closures)

    func saveLoggedNote(_ noteText: String, for rfi: RFI) {
        rfi.aiContextAccepted = false
        rfi.loggedNote = noteText
        rfi.updatedAt = Date()
        let fromDetail = cameFromDetailForNote
        cameFromDetailForNote = false
        if saveContext("save RFI note") {
            if fromDetail {
                queueRFINoteSync(for: rfi)
            }
            router.back()
        }
    }

    func cancelLoggedNote() {
        cameFromDetailForNote = false
        router.back()
    }

    // MARK: - Persistence

    @discardableResult
    func saveContext(_ action: String) -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            persistenceErrorMessage = "Obli could not \(action). \(error.localizedDescription)"
            return false
        }
    }

    private func logRuntimeMode() {
        #if DEBUG
        print("Obli runtime: backendEnabled=\(environment.config.backendEnabled), procoreEnabled=\(environment.config.procoreEnabled), apiBaseURL=\(environment.config.apiBaseURL.absoluteString)")
        #endif
    }
}
