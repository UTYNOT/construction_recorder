import Foundation
import Testing
@testable import Construction_Recorder

struct SyncQueueProcessorTests {
    @Test func queuedJobDrainsToAwaitingResponse() async throws {
        let client = RecordingProcoreAPIClient()
        let project = makeProject()
        let rfi = makeReadyRFI(project: project)
        let attachment = Construction_Recorder.Attachment(
            localFilePath: "/tmp/photo.jpg",
            mimeType: "image/jpeg",
            uploadState: .local,
            projectName: project.name,
            uploadedBy: "Sam Carter",
            rfi: rfi
        )
        rfi.attachments = [attachment]
        rfi.aiContextAccepted = true
        rfi.aiContextRelatedRecordID = "RFI-0417"
        rfi.loggedNote = "Field team prefers a note over the suggested context."
        let job = makeJob(for: rfi, state: .queued)
        var saveActions: [String] = []
        let processor = SyncQueueProcessor(procoreAPIClient: client) { action in
            saveActions.append(action)
            return true
        }

        await processor.drainCreateRFIQueue(jobs: [job], rfis: [rfi], isNetworkReachable: true)

        let requests = await client.submittedRequests()
        #expect(requests.count == 1)
        #expect(requests.first?.idempotencyKey == rfi.idempotencyKey)
        #expect(requests.first?.attachmentLocalIDs == [attachment.localID])
        #expect(requests.first?.acceptedAIContextRelatedRecordID == "RFI-0417")
        #expect(requests.first?.loggedNote == "Field team prefers a note over the suggested context.")
        #expect(job.state == .succeeded)
        #expect(job.retryCount == 1)
        #expect(job.lastError == nil)
        #expect(rfi.status == .awaitingResponse)
        #expect(rfi.procoreNumber == "RFI-777")
        #expect(attachment.uploadState == .uploaded)
        #expect(attachment.procoreAttachmentID == "mock-\(attachment.localID.uuidString)")
        #expect(project.lastSyncAt != nil)
        #expect(saveActions.contains("complete RFI sync"))
    }

    @Test func retryFailedJobDoesNotGetStuckRunning() async throws {
        let client = RecordingProcoreAPIClient()
        let rfi = makeReadyRFI(project: makeProject())
        let job = makeJob(for: rfi, state: .failed, retryCount: 2, lastError: "Timeout")
        let processor = SyncQueueProcessor(procoreAPIClient: client) { _ in true }

        await processor.syncCreateRFIJob(job, rfis: [rfi], isNetworkReachable: true)

        #expect(await client.submittedRequests().count == 1)
        #expect(job.state == .succeeded)
        #expect(job.retryCount == 3)
        #expect(job.lastError == nil)
        #expect(rfi.status == .awaitingResponse)
    }

    @Test func offlineRetryKeepsJobQueued() async throws {
        let client = RecordingProcoreAPIClient()
        let rfi = makeReadyRFI(project: makeProject())
        let job = makeJob(for: rfi, state: .failed, retryCount: 1, lastError: "No signal")
        let processor = SyncQueueProcessor(procoreAPIClient: client) { _ in true }

        await processor.syncCreateRFIJob(job, rfis: [rfi], isNetworkReachable: false)

        #expect(await client.submittedRequests().isEmpty)
        #expect(job.state == .queued)
        #expect(job.retryCount == 1)
        #expect(job.lastError == "No signal")
        #expect(rfi.status == .readyToSync)
    }

    @Test func invalidRFIStopsQueuedSync() async throws {
        let client = RecordingProcoreAPIClient()
        let rfi = makeReadyRFI(project: makeProject())
        rfi.rfiManager = " "
        let job = makeJob(for: rfi, state: .queued)
        let processor = SyncQueueProcessor(procoreAPIClient: client) { _ in true }

        await processor.syncCreateRFIJob(job, rfis: [rfi], isNetworkReachable: true)

        #expect(await client.submittedRequests().isEmpty)
        #expect(job.state == .failed)
        #expect(job.lastError == "Required fields changed after this RFI was queued.")
        #expect(rfi.status == .draft)
    }

    @Test func missingProcoreDestinationStopsQueuedSync() async throws {
        let client = RecordingProcoreAPIClient()
        let project = makeProject()
        project.procoreProjectID = nil
        let rfi = makeReadyRFI(project: project)
        let job = makeJob(for: rfi, state: .queued)
        var saveActions: [String] = []
        let processor = SyncQueueProcessor(procoreAPIClient: client) { action in
            saveActions.append(action)
            return true
        }

        await processor.syncCreateRFIJob(job, rfis: [rfi], isNetworkReachable: true)

        #expect(await client.submittedRequests().isEmpty)
        #expect(job.state == .failed)
        #expect(job.lastError == "Procore company and project IDs are required before this RFI can sync.")
        #expect(rfi.status == .syncFailed)
        #expect(saveActions == ["pause RFI sync without Procore destination"])
    }

    @Test func statusJobUpdatesResponseFromProcore() async throws {
        let client = RecordingProcoreAPIClient()
        await client.setStatusResult(
            ProcoreRFIStatusResult(
                status: .responded,
                ballInCourt: "Sam Carter",
                responseText: "Proceed with revised embed plate placement.",
                responseAuthor: "Elena Voss",
                respondedAt: Date(timeIntervalSince1970: 1_767_139_200)
            )
        )
        let project = makeProject()
        let rfi = makeReadyRFI(project: project)
        rfi.status = .awaitingResponse
        rfi.procoreID = "928812"
        rfi.procoreNumber = "RFI-0428"
        let job = SyncJob(
            operation: .fetchStatus,
            entityLocalID: rfi.localID,
            idempotencyKey: rfi.idempotencyKey,
            payloadSummary: "Fetch status for RFI-0428"
        )
        var saveActions: [String] = []
        let processor = SyncQueueProcessor(procoreAPIClient: client) { action in
            saveActions.append(action)
            return true
        }

        await processor.syncRFIStatusJob(job, rfis: [rfi], isNetworkReachable: true)

        #expect(await client.statusRequests() == ["C-117/P-2184/928812"])
        #expect(job.state == .succeeded)
        #expect(rfi.status == .responded)
        #expect(rfi.ballInCourt == "Sam Carter")
        #expect(rfi.responseText == "Proceed with revised embed plate placement.")
        #expect(rfi.responseAuthor == "Elena Voss")
        #expect(rfi.respondedAt == Date(timeIntervalSince1970: 1_767_139_200))
        #expect(project.lastSyncAt != nil)
        #expect(saveActions.contains("complete RFI status sync"))
    }

    @Test func noteJobLogsFieldNoteToProcore() async throws {
        let client = RecordingProcoreAPIClient()
        let project = makeProject()
        let rfi = makeReadyRFI(project: project)
        rfi.status = .awaitingResponse
        rfi.procoreID = "928812"
        rfi.loggedNote = "AI context missed the revised embed detail."
        let job = SyncJob(
            operation: .logRFINote,
            entityLocalID: rfi.localID,
            idempotencyKey: "note-key",
            payloadSummary: "Sync RFI note"
        )
        var saveActions: [String] = []
        let processor = SyncQueueProcessor(procoreAPIClient: client) { action in
            saveActions.append(action)
            return true
        }

        await processor.syncRFINoteJob(job, rfis: [rfi], isNetworkReachable: true)

        let requests = await client.noteRequests()
        #expect(requests.count == 1)
        #expect(requests.first?.companyID == "C-117")
        #expect(requests.first?.projectID == "P-2184")
        #expect(requests.first?.rfiID == "928812")
        #expect(requests.first?.note == "AI context missed the revised embed detail.")
        #expect(requests.first?.idempotencyKey == "note-key")
        #expect(job.state == .succeeded)
        #expect(job.retryCount == 1)
        #expect(job.lastError == nil)
        #expect(project.lastSyncAt != nil)
        #expect(saveActions.contains("complete RFI note sync"))
    }

    @Test func offlineNoteJobStaysQueued() async throws {
        let client = RecordingProcoreAPIClient()
        let rfi = makeReadyRFI(project: makeProject())
        rfi.procoreID = "928812"
        rfi.loggedNote = "Log this later."
        let job = SyncJob(
            operation: .logRFINote,
            entityLocalID: rfi.localID,
            idempotencyKey: "note-key",
            payloadSummary: "Sync RFI note",
            state: .failed
        )
        let processor = SyncQueueProcessor(procoreAPIClient: client) { _ in true }

        await processor.syncRFINoteJob(job, rfis: [rfi], isNetworkReachable: false)

        #expect(await client.noteRequests().isEmpty)
        #expect(job.state == .queued)
        #expect(job.retryCount == 0)
    }

    private func makeProject() -> Project {
        Project(
            procoreProjectID: "P-2184",
            procoreCompanyID: "C-117",
            name: "Mercer Tower",
            code: "MER-L2",
            address: "117 Mercer Street",
            role: "Superintendent",
            phase: "Structure",
            defaultRFIManager: "Nora Kim"
        )
    }

    private func makeReadyRFI(project: Project) -> RFI {
        RFI(
            idempotencyKey: "stable-rfi-key",
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            status: .readyToSync,
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss",
            project: project
        )
    }

    private func makeJob(for rfi: RFI, state: SyncJobState, retryCount: Int = 0, lastError: String? = nil) -> SyncJob {
        SyncJob(
            operation: .createRFI,
            entityLocalID: rfi.localID,
            idempotencyKey: rfi.idempotencyKey,
            payloadSummary: "Create \(rfi.subject)",
            retryCount: retryCount,
            lastError: lastError,
            state: state
        )
    }
}

private actor RecordingProcoreAPIClient: ProcoreAPIClient {
    private var requests: [RFISubmitRequest] = []
    private var rfiStatusRequests: [String] = []
    private var rfiNoteRequests: [ProcoreRFINoteRequest] = []
    private var rfiStatusResult = ProcoreRFIStatusResult(
        status: .awaitingResponse,
        ballInCourt: "Elena Voss",
        responseText: nil,
        responseAuthor: nil,
        respondedAt: nil
    )

    func fetchProjects() async throws -> [ProcoreProjectSummary] {
        []
    }

    func fetchDirectory(companyID: String, projectID: String) async throws -> [DirectoryPerson] {
        []
    }

    func submitRFI(_ request: RFISubmitRequest) async throws -> String {
        requests.append(request)
        return "RFI-777"
    }

    func fetchRFIStatus(companyID: String, projectID: String, rfiID: String) async throws -> ProcoreRFIStatusResult {
        rfiStatusRequests.append("\(companyID)/\(projectID)/\(rfiID)")
        return rfiStatusResult
    }

    func logRFINote(_ request: ProcoreRFINoteRequest) async throws {
        rfiNoteRequests.append(request)
    }

    func submittedRequests() -> [RFISubmitRequest] {
        requests
    }

    func setStatusResult(_ result: ProcoreRFIStatusResult) {
        rfiStatusResult = result
    }

    func statusRequests() -> [String] {
        rfiStatusRequests
    }

    func noteRequests() -> [ProcoreRFINoteRequest] {
        rfiNoteRequests
    }
}
