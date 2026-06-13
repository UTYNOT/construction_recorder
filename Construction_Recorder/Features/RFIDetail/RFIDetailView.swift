import SwiftUI

struct RFIDetailView: View {
    enum Action {
        case retrySync
        case refreshStatus
        case markClosed
        case reopen
        case logNote
    }

    var rfi: RFI
    var syncJobs: [SyncJob] = []
    var onAction: (Action) -> Void
    var onBack: () -> Void

    private var statusTone: ObliBadge.Tone {
        switch rfi.status {
        case .syncFailed: .red
        case .draft, .readyToSync: .amber
        case .awaitingResponse, .syncing, .inReview: .yellow
        case .synced, .responded, .closed: .green
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text(rfi.procoreNumber ?? "New RFI")
                        .font(ObliTypography.title())
                    Text(rfi.project?.name ?? "Project")
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
                ObliBadge(title: rfi.status.rawValue, tone: statusTone)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: ObliSpacing.lg) {
                    if rfi.status == .readyToSync {
                        SyncStrip(state: .pending(1))
                    }

                    Text(rfi.subject)
                        .font(ObliTypography.title(22))
                        .foregroundStyle(ObliColors.slate950)

                    TimelineView(rfi: rfi, syncJobs: syncJobs)

                    ObliCard {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Question")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)

                            Text(rfi.question)
                                .font(ObliTypography.body(15))
                                .foregroundStyle(ObliColors.slate800)
                                .lineSpacing(4)
                        }
                    }

                    ObliCard {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Project context")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)

                            InfoRow(label: "Location", value: rfi.location)
                            InfoRow(label: "Spec section", value: rfi.specification)
                            InfoRow(label: "Drawing", value: rfi.drawing)
                            InfoRow(label: "Ball in court", value: rfi.ballInCourt)
                        }
                    }

                    if !rfi.attachments.isEmpty {
                        ObliCard {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text("Evidence")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                ForEach(rfi.attachments) { attachment in
                                    AttachmentStatusRow(attachment: attachment)
                                }
                            }
                        }
                    }

                    if shouldShowResponseCard {
                        ObliCard(accent: ObliColors.fieldGreen) {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text("Response")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                Text(rfi.responseText)
                                    .font(ObliTypography.body(14))
                                    .foregroundStyle(ObliColors.slate800)
                                    .lineSpacing(3)

                                if !rfi.responseAuthor.isEmpty {
                                    Text(rfi.responseAuthor)
                                        .font(ObliTypography.mono(11))
                                        .foregroundStyle(ObliColors.slate600)
                                }
                            }
                        }
                    }

                    if shouldShowContextCard {
                        ObliCard(accent: rfi.aiContextAccepted ? ObliColors.blueprintBlue : ObliColors.cautionYellow) {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text(contextTitle)
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                Text(contextBody)
                                    .font(ObliTypography.body(14))
                                    .foregroundStyle(ObliColors.slate800)
                                    .lineSpacing(3)

                                if shouldShowContextSource {
                                    Text(rfi.aiContextSource)
                                        .font(ObliTypography.mono(11))
                                        .foregroundStyle(ObliColors.slate600)
                                }

                                if let relatedRecordID = rfi.aiContextRelatedRecordID {
                                    ObliTag(title: relatedRecordID, systemImage: "number")
                                }
                            }
                        }
                    }

                    if !syncJobs.isEmpty {
                        ObliCard {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text("Sync history")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                ForEach(syncJobs) { job in
                                    SyncJobRow(job: job)
                                }
                            }
                        }
                    }
                }
                .padding(ObliSpacing.lg)
            }

            VStack(spacing: ObliSpacing.sm) {
                HStack(spacing: ObliSpacing.md) {
                    ObliButton(title: "Open in Procore", systemImage: "link", variant: .secondary) {}
                    ObliButton(title: "Log note", systemImage: "square.and.pencil", variant: .secondary) {
                        onAction(.logNote)
                    }
                }
                ObliButton(title: primaryActionTitle, systemImage: primaryActionIcon, isDisabled: primaryActionIsDisabled) {
                    switch rfi.status {
                    case .readyToSync, .syncFailed:
                        onAction(.retrySync)
                    case .responded:
                        onAction(.markClosed)
                    case .awaitingResponse, .synced:
                        onAction(.refreshStatus)
                    case .closed:
                        onAction(.reopen)
                    default:
                        break
                    }
                }
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var primaryActionTitle: String {
        switch rfi.status {
        case .readyToSync, .syncFailed: "Retry sync"
        case .syncing: "Syncing..."
        case .responded: "Mark closed"
        case .awaitingResponse, .synced: "Refresh Procore status"
        case .draft, .inReview: "Awaiting review"
        case .closed: "Reopen RFI"
        }
    }

    private var primaryActionIcon: String {
        switch rfi.status {
        case .readyToSync, .syncFailed: "arrow.clockwise"
        case .syncing: "arrow.triangle.2.circlepath"
        case .responded: "checkmark"
        case .awaitingResponse, .synced: "arrow.triangle.2.circlepath"
        case .draft, .inReview: "doc.text.magnifyingglass"
        case .closed: "arrow.uturn.backward"
        }
    }

    private var primaryActionIsDisabled: Bool {
        switch rfi.status {
        case .syncing, .draft, .inReview:
            true
        default:
            false
        }
    }

    private var shouldShowContextCard: Bool {
        !rfi.aiContextSummary.isEmpty || !rfi.loggedNote.isEmpty
    }

    private var shouldShowResponseCard: Bool {
        !rfi.responseText.isEmpty
    }

    private var contextTitle: String {
        if !rfi.loggedNote.isEmpty && !rfi.aiContextAccepted {
            return "Logged note"
        }
        return rfi.aiContextAccepted ? "Accepted AI context" : "AI context pending review"
    }

    private var contextBody: String {
        if !rfi.loggedNote.isEmpty && !rfi.aiContextAccepted {
            return rfi.loggedNote
        }
        return rfi.aiContextSummary
    }

    private var shouldShowContextSource: Bool {
        !rfi.aiContextSource.isEmpty && (rfi.aiContextAccepted || rfi.loggedNote.isEmpty)
    }
}

private struct AttachmentStatusRow: View {
    var attachment: Attachment

    private var stateTone: ObliBadge.Tone {
        switch attachment.uploadState {
        case .local, .readyToUpload: .amber
        case .uploading: .yellow
        case .uploaded: .green
        case .failed: .red
        }
    }

    var body: some View {
        HStack(spacing: ObliSpacing.md) {
            RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                .fill(ObliColors.slate100)
                .frame(width: 48, height: 48)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundStyle(ObliColors.slate400)
                }

            VStack(alignment: .leading, spacing: 5) {
                Text(URL(fileURLWithPath: attachment.localFilePath).lastPathComponent)
                    .font(ObliTypography.body(13, weight: .medium))
                    .foregroundStyle(ObliColors.slate800)
                    .lineLimit(1)

                HStack(spacing: ObliSpacing.sm) {
                    ObliBadge(title: attachment.uploadState.rawValue, tone: stateTone, showsDot: true)
                    if let procoreAttachmentID = attachment.procoreAttachmentID {
                        ObliTag(title: procoreAttachmentID, systemImage: "paperclip")
                    }
                }
            }

            Spacer()
        }
    }
}

private struct TimelineView: View {
    var rfi: RFI
    var syncJobs: [SyncJob]

    private var latestSyncJob: SyncJob? {
        syncJobs.first
    }

    var body: some View {
        ObliCard {
            VStack(alignment: .leading, spacing: 0) {
                TimelineNode(title: "Captured from voice note", detail: "Local audio saved before any network call", isDone: true)
                TimelineNode(title: draftTitle, detail: draftDetail, isDone: rfi.status != .draft)
                TimelineNode(title: syncTitle, detail: syncDetail, isDone: syncIsDone)
                TimelineNode(title: rfi.status == .responded || rfi.status == .closed ? "Response received" : "Awaiting response", detail: rfi.ballInCourt.isEmpty ? "No ball-in-court assigned" : rfi.ballInCourt, isDone: rfi.status == .responded || rfi.status == .closed)
                TimelineNode(title: rfi.status == .closed ? "Closed" : "Closeout pending", detail: rfi.respondedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Waiting for final review", isDone: rfi.status == .closed, isLast: true)
            }
        }
    }

    private var draftTitle: String {
        rfi.status == .draft ? "Drafted locally" : "Reviewed and queued"
    }

    private var draftDetail: String {
        if let submittedAt = rfi.submittedAt {
            return submittedAt.formatted(date: .abbreviated, time: .shortened)
        }
        return rfi.updatedAt.formatted(date: .abbreviated, time: .shortened)
    }

    private var syncTitle: String {
        switch latestSyncJob?.state {
        case .running: "Syncing with Procore"
        case .failed: "Sync failed"
        case .succeeded: "Submitted to Procore"
        case .queued: "Queued for Procore"
        case .conflict: "Needs sync review"
        case nil:
            rfi.status == .draft ? "Not queued yet" : "Queued for Procore"
        }
    }

    private var syncDetail: String {
        guard let latestSyncJob else {
            return rfi.idempotencyKey
        }

        if let lastError = latestSyncJob.lastError, !lastError.isEmpty {
            return lastError
        }

        let retry = latestSyncJob.retryCount == 0 ? "no retries" : "\(latestSyncJob.retryCount) retry\(latestSyncJob.retryCount == 1 ? "" : "ies")"
        return "\(latestSyncJob.payloadSummary) · \(retry)"
    }

    private var syncIsDone: Bool {
        rfi.status != .draft && rfi.status != .syncFailed && latestSyncJob?.state != .failed
    }
}

private struct TimelineNode: View {
    var title: String
    var detail: String
    var isDone: Bool
    var isLast = false

    var body: some View {
        HStack(alignment: .top, spacing: ObliSpacing.md) {
            VStack(spacing: 2) {
                Circle()
                    .fill(isDone ? ObliColors.fieldGreen : ObliColors.amber)
                    .frame(width: 24, height: 24)
                    .overlay {
                        Image(systemName: isDone ? "checkmark" : "circle.fill")
                            .font(.system(size: isDone ? 11 : 7, weight: .bold))
                            .foregroundStyle(isDone ? .white : ObliColors.slate950)
                    }

                if !isLast {
                    Rectangle()
                        .fill(isDone ? ObliColors.fieldGreen : ObliColors.slate200)
                        .frame(width: 2, height: 34)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(ObliTypography.body(14, weight: .semibold))
                    .foregroundStyle(ObliColors.slate950)
                Text(detail)
                    .font(ObliTypography.mono(11))
                    .foregroundStyle(ObliColors.slate600)
            }
            .padding(.bottom, isLast ? 0 : ObliSpacing.md)

            Spacer()
        }
    }
}

private struct SyncJobRow: View {
    var job: SyncJob

    private var stateTone: ObliBadge.Tone {
        switch job.state {
        case .queued: .amber
        case .running: .yellow
        case .succeeded: .green
        case .failed, .conflict: .red
        }
    }

    private var metaLine: String {
        let retries = job.retryCount == 0 ? "no retries" : "\(job.retryCount) retr\(job.retryCount == 1 ? "y" : "ies")"
        return "\(job.operation.rawValue) · \(retries)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ObliBadge(title: job.state.rawValue, tone: stateTone, showsDot: true)
                Spacer()
                Text(job.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(ObliTypography.mono(11))
                    .foregroundStyle(ObliColors.slate600)
            }

            Text(job.payloadSummary)
                .font(ObliTypography.body(13, weight: .medium))
                .foregroundStyle(ObliColors.slate800)

            Text(metaLine)
                .font(ObliTypography.mono(11))
                .foregroundStyle(ObliColors.slate600)

            if let lastError = job.lastError, !lastError.isEmpty {
                Text(lastError)
                    .font(ObliTypography.body(12))
                    .foregroundStyle(ObliColors.brickRed)
            }
        }
        .padding(.vertical, ObliSpacing.xs)
    }
}

private struct InfoRow: View {
    var label: String
    var value: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(ObliTypography.body(13))
                .foregroundStyle(ObliColors.slate600)
            Spacer()
            Text(value.isEmpty ? "Not set" : value)
                .font(ObliTypography.mono(12, weight: .medium))
                .foregroundStyle(ObliColors.slate800)
                .multilineTextAlignment(.trailing)
        }
    }
}
