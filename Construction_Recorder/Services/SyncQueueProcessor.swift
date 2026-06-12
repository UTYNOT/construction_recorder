import Foundation

struct SyncQueueProcessor {
    private let procoreAPIClient: ProcoreAPIClient
    private let save: (String) -> Bool
    private let now: () -> Date

    init(
        procoreAPIClient: ProcoreAPIClient,
        save: @escaping (String) -> Bool,
        now: @escaping () -> Date = Date.init
    ) {
        self.procoreAPIClient = procoreAPIClient
        self.save = save
        self.now = now
    }

    func drainCreateRFIQueue(jobs: [SyncJob], rfis: [RFI], isNetworkReachable: Bool) async {
        guard isNetworkReachable else { return }

        let createJobs = jobs
            .filter { $0.operation == .createRFI && ($0.state == .queued || $0.state == .failed) }
            .sorted { $0.createdAt < $1.createdAt }

        for job in createJobs {
            await syncCreateRFIJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
        }

        let noteJobs = jobs
            .filter { $0.operation == .logRFINote && ($0.state == .queued || $0.state == .failed) }
            .sorted { $0.createdAt < $1.createdAt }

        for job in noteJobs {
            await syncRFINoteJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
        }

        let statusJobs = jobs
            .filter { $0.operation == .fetchStatus && ($0.state == .queued || $0.state == .failed) }
            .sorted { $0.createdAt < $1.createdAt }

        for job in statusJobs {
            await syncRFIStatusJob(job, rfis: rfis, isNetworkReachable: isNetworkReachable)
        }
    }

    func syncCreateRFIJob(_ job: SyncJob, rfis: [RFI], isNetworkReachable: Bool) async {
        guard job.operation == .createRFI else { return }
        guard let rfi = rfis.first(where: { $0.localID == job.entityLocalID }) else { return }
        guard rfi.isReadyForSubmit else {
            rfi.status = .draft
            rfi.updatedAt = now()
            job.state = .failed
            job.lastError = "Required fields changed after this RFI was queued."
            job.updatedAt = now()
            _ = save("pause invalid RFI sync")
            return
        }

        guard rfi.isProcoreDestinationReady else {
            rfi.status = .syncFailed
            rfi.updatedAt = now()
            job.state = .failed
            job.lastError = "Procore company and project IDs are required before this RFI can sync."
            job.updatedAt = now()
            _ = save("pause RFI sync without Procore destination")
            return
        }

        guard isNetworkReachable else {
            job.state = .queued
            job.updatedAt = now()
            rfi.status = .readyToSync
            rfi.updatedAt = now()
            _ = save("keep RFI queued offline")
            return
        }

        job.state = .running
        job.retryCount += 1
        job.lastError = nil
        job.updatedAt = now()
        rfi.status = .syncing
        rfi.updatedAt = now()
        _ = save("start RFI sync")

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
            let procoreNumber = try await procoreAPIClient.submitRFI(request)
            job.state = .succeeded
            job.lastError = nil
            job.nextRetryAt = nil
            job.updatedAt = now()
            rfi.procoreNumber = procoreNumber
            rfi.procoreID = "mock-\(procoreNumber)"
            rfi.status = .awaitingResponse
            rfi.ballInCourt = rfi.assignees
            rfi.submittedAt = rfi.submittedAt ?? now()
            rfi.updatedAt = now()
            rfi.project?.lastSyncAt = now()
            for attachment in rfi.attachments {
                attachment.uploadState = .uploaded
                attachment.procoreAttachmentID = "mock-\(attachment.localID.uuidString)"
            }
            _ = save("complete RFI sync")
        } catch {
            job.state = .failed
            job.lastError = error.localizedDescription
            job.nextRetryAt = Calendar.current.date(byAdding: .minute, value: min(30, max(5, job.retryCount * 5)), to: now())
            job.updatedAt = now()
            rfi.status = .syncFailed
            rfi.updatedAt = now()
            _ = save("record RFI sync failure")
        }
    }

    func syncRFIStatusJob(_ job: SyncJob, rfis: [RFI], isNetworkReachable: Bool) async {
        guard job.operation == .fetchStatus else { return }
        guard let rfi = rfis.first(where: { $0.localID == job.entityLocalID }) else { return }

        guard isNetworkReachable else {
            job.state = .queued
            job.updatedAt = now()
            _ = save("keep RFI status fetch queued offline")
            return
        }

        guard let companyID = rfi.project?.procoreCompanyID,
              let projectID = rfi.project?.procoreProjectID,
              let rfiID = rfi.procoreID ?? rfi.procoreNumber else {
            job.state = .failed
            job.lastError = "Procore company, project, and RFI IDs are required before status can sync."
            job.updatedAt = now()
            _ = save("pause RFI status sync without Procore IDs")
            return
        }

        job.state = .running
        job.retryCount += 1
        job.lastError = nil
        job.updatedAt = now()
        _ = save("start RFI status sync")

        do {
            let status = try await procoreAPIClient.fetchRFIStatus(companyID: companyID, projectID: projectID, rfiID: rfiID)
            rfi.status = status.status
            if !status.ballInCourt.isEmpty {
                rfi.ballInCourt = status.ballInCourt
            }
            if let responseText = status.responseText, !responseText.isEmpty {
                rfi.responseText = responseText
                rfi.responseAuthor = status.responseAuthor ?? rfi.responseAuthor
                rfi.respondedAt = status.respondedAt ?? rfi.respondedAt ?? now()
                if rfi.status == .awaitingResponse || rfi.status == .synced {
                    rfi.status = .responded
                }
            }
            rfi.updatedAt = now()
            rfi.project?.lastSyncAt = now()
            job.state = .succeeded
            job.lastError = nil
            job.nextRetryAt = nil
            job.updatedAt = now()
            _ = save("complete RFI status sync")
        } catch {
            job.state = .failed
            job.lastError = error.localizedDescription
            job.nextRetryAt = Calendar.current.date(byAdding: .minute, value: min(30, max(5, job.retryCount * 5)), to: now())
            job.updatedAt = now()
            _ = save("record RFI status sync failure")
        }
    }

    func syncRFINoteJob(_ job: SyncJob, rfis: [RFI], isNetworkReachable: Bool) async {
        guard job.operation == .logRFINote else { return }
        guard let rfi = rfis.first(where: { $0.localID == job.entityLocalID }) else { return }

        guard !rfi.loggedNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            job.state = .failed
            job.lastError = "A note is required before Obli can log it to Procore."
            job.updatedAt = now()
            _ = save("pause empty RFI note sync")
            return
        }

        guard isNetworkReachable else {
            job.state = .queued
            job.updatedAt = now()
            _ = save("keep RFI note queued offline")
            return
        }

        guard let companyID = rfi.project?.procoreCompanyID,
              let projectID = rfi.project?.procoreProjectID,
              let rfiID = rfi.procoreID ?? rfi.procoreNumber else {
            job.state = .failed
            job.lastError = "Procore company, project, and RFI IDs are required before notes can sync."
            job.updatedAt = now()
            _ = save("pause RFI note sync without Procore IDs")
            return
        }

        job.state = .running
        job.retryCount += 1
        job.lastError = nil
        job.updatedAt = now()
        _ = save("start RFI note sync")

        let request = ProcoreRFINoteRequest(
            companyID: companyID,
            projectID: projectID,
            rfiID: rfiID,
            note: rfi.loggedNote,
            idempotencyKey: job.idempotencyKey
        )

        do {
            try await procoreAPIClient.logRFINote(request)
            job.state = .succeeded
            job.lastError = nil
            job.nextRetryAt = nil
            job.updatedAt = now()
            rfi.updatedAt = now()
            rfi.project?.lastSyncAt = now()
            _ = save("complete RFI note sync")
        } catch {
            job.state = .failed
            job.lastError = error.localizedDescription
            job.nextRetryAt = Calendar.current.date(byAdding: .minute, value: min(30, max(5, job.retryCount * 5)), to: now())
            job.updatedAt = now()
            rfi.updatedAt = now()
            _ = save("record RFI note sync failure")
        }
    }
}
