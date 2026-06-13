import SwiftUI

struct RFIDetailView: View {
    enum Action {
        case retrySync
        case refreshStatus
        case markClosed
        case reopen
        case logNote
        case editRFI
        case addComment(String)
    }

    var rfi: RFI
    var syncJobs: [SyncJob] = []
    var onAction: (Action) -> Void
    var onBack: () -> Void
    /// Downloads a response attachment to a local file (via the backend proxy),
    /// or returns nil if it couldn't be fetched. Supplied by the app root.
    var onOpenAttachment: (RFIResponseAttachment) async -> URL? = { _ in nil }

    @State private var commentText = ""
    @State private var previewItem: PreviewItem?
    @State private var loadingAttachmentID: String?
    @State private var attachmentError: String?

    /// The RFI exists in Procore, so post-submit actions (edit, comment, refresh)
    /// are available regardless of open/closed status.
    private var isInProcore: Bool {
        rfi.procoreID != nil || rfi.procoreNumber != nil
    }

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
                    Text(rfi.displayNumber ?? "New RFI")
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

                            // The request's Procore attachments live with the question
                            // (matches Procore's "Request → Attachments").
                            ForEach(questionAttachments) { attachment in
                                AttachmentChip(
                                    attachment: attachment,
                                    isLoading: loadingAttachmentID == attachment.id,
                                    action: { openAttachment(attachment) }
                                )
                            }
                        }
                    }

                    if hasProjectContext {
                        ObliCard {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text("Project context")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                if !rfi.location.isEmpty { InfoRow(label: "Location", value: rfi.location, icon: "mappin.and.ellipse") }
                                if !rfi.specification.isEmpty { InfoRow(label: "Spec section", value: rfi.specification, icon: "doc.text") }
                                if !rfi.drawing.isEmpty { InfoRow(label: "Drawing", value: rfi.drawing, icon: "ruler") }
                                if !rfi.costCode.isEmpty { InfoRow(label: "Cost code", value: rfi.costCode, icon: "number") }
                                if !rfi.rfiStage.isEmpty { InfoRow(label: "RFI stage", value: rfi.rfiStage, icon: "flag") }
                                if !rfi.reference.isEmpty { InfoRow(label: "Reference", value: rfi.reference, icon: "link") }
                                if !rfi.ballInCourt.isEmpty { InfoRow(label: "Ball in court", value: rfi.ballInCourt, icon: "person.fill") }
                                if rfi.isPrivate { InfoRow(label: "Visibility", value: "Private", icon: "lock.fill") }
                            }
                        }
                    }

                    if !rfi.attachments.isEmpty {
                        AttachmentsEditor(
                            title: "EVIDENCE",
                            attachments: rfi.attachments,
                            attachmentStore: nil,
                            projectID: nil,
                            allowsEditing: false
                        )
                    }

                    if isInProcore {
                        ConversationCard(
                            rfi: rfi,
                            commentText: $commentText,
                            loadingAttachmentID: loadingAttachmentID,
                            onTapAttachment: openAttachment
                        ) { text in
                            onAction(.addComment(text))
                            commentText = ""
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

                    if !visibleSyncJobs.isEmpty {
                        ObliCard {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                Text("Sync history")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)

                                ForEach(visibleSyncJobs) { job in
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
                    if isInProcore {
                        ObliButton(title: "Edit RFI", systemImage: "pencil", variant: .secondary) {
                            onAction(.editRFI)
                        }
                    } else {
                        ObliButton(title: "Log note", systemImage: "square.and.pencil", variant: .secondary) {
                            onAction(.logNote)
                        }
                    }
                }
                if rfi.status == .closed {
                    ObliButton(title: "Refresh Procore status", systemImage: "arrow.triangle.2.circlepath", variant: .secondary) {
                        onAction(.refreshStatus)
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
        .sheet(item: $previewItem) { item in
            QuickLookPreview(url: item.url)
                .ignoresSafeArea()
        }
        .alert("Couldn't open attachment", isPresented: attachmentErrorBinding) {
            Button("OK", role: .cancel) { attachmentError = nil }
        } message: {
            Text(attachmentError ?? "Obli couldn't download that file from Procore.")
        }
    }

    private func openAttachment(_ attachment: RFIResponseAttachment) {
        guard loadingAttachmentID == nil else { return }
        loadingAttachmentID = attachment.id
        Task {
            let url = await onOpenAttachment(attachment)
            loadingAttachmentID = nil
            if let url {
                previewItem = PreviewItem(id: attachment.id, url: url)
            } else {
                attachmentError = "Obli couldn't open \(attachment.displayName). It may still be processing on Procore."
            }
        }
    }

    private var attachmentErrorBinding: Binding<Bool> {
        Binding { attachmentError != nil } set: { if !$0 { attachmentError = nil } }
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

    /// Collapse routine status polls — keep every create/update/upload/note plus
    /// only the newest status fetch — so the trail reads as milestones, not spam.
    private var visibleSyncJobs: [SyncJob] {
        var keptFetch = false
        return syncJobs.filter { job in
            guard job.operation == .fetchStatus else { return true }
            if keptFetch { return false }
            keptFetch = true
            return true
        }
    }

    /// Attachments on the original question (the request's Procore files).
    private var questionAttachments: [RFIResponseAttachment] {
        rfi.thread.first(where: { $0.isQuestion })?.attachments ?? []
    }

    private var hasProjectContext: Bool {
        !rfi.location.isEmpty || !rfi.specification.isEmpty || !rfi.drawing.isEmpty || !rfi.ballInCourt.isEmpty
            || !rfi.costCode.isEmpty || !rfi.rfiStage.isEmpty || !rfi.reference.isEmpty || rfi.isPrivate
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

private struct ConversationCard: View {
    var rfi: RFI
    @Binding var commentText: String
    var loadingAttachmentID: String?
    var onTapAttachment: (RFIResponseAttachment) -> Void
    var onSend: (String) -> Void

    private var trimmed: String {
        commentText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Replies only — the question itself lives in its own card above, so this
    // section is purely the back-and-forth with the office.
    private var replies: [RFIThreadEntry] {
        rfi.thread.filter { !$0.isQuestion }
    }

    var body: some View {
        ObliCard {
            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                Text("Responses")
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)

                if replies.isEmpty {
                    if !rfi.responseText.isEmpty {
                        ThreadBubble(author: rfi.responseAuthor.isEmpty ? "Procore" : rfi.responseAuthor, text: rfi.responseText, isQuestion: false, date: rfi.respondedAt)
                    } else {
                        Text("No responses yet. Add a comment for the office, or refresh to pull the latest from Procore.")
                            .font(ObliTypography.body(13))
                            .foregroundStyle(ObliColors.slate600)
                            .lineSpacing(3)
                    }
                } else {
                    ForEach(replies) { entry in
                        ThreadBubble(
                            author: entry.author.isEmpty ? "Procore" : entry.author,
                            text: entry.body,
                            isQuestion: false,
                            date: entry.createdAt,
                            attachments: entry.attachments,
                            loadingAttachmentID: loadingAttachmentID,
                            onTapAttachment: onTapAttachment
                        )
                    }
                }

                HStack(spacing: ObliSpacing.sm) {
                    TextField("Add a comment for the office…", text: $commentText, axis: .vertical)
                        .font(ObliTypography.body(15))
                        .textFieldStyle(.plain)
                    Button {
                        if !trimmed.isEmpty { onSend(trimmed) }
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(trimmed.isEmpty ? ObliColors.slate400 : ObliColors.amber)
                    }
                    .buttonStyle(.plain)
                    .disabled(trimmed.isEmpty)
                }
                .padding(.horizontal, ObliSpacing.md)
                .frame(minHeight: ObliSpacing.tapTarget)
                .background(ObliColors.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                        .stroke(ObliColors.slate200, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
            }
        }
    }
}

private struct ThreadBubble: View {
    var author: String
    var text: String
    var isQuestion: Bool
    var date: Date?
    var attachments: [RFIResponseAttachment] = []
    var loadingAttachmentID: String? = nil
    var onTapAttachment: (RFIResponseAttachment) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(author)
                    .font(ObliTypography.body(13, weight: .semibold))
                    .foregroundStyle(ObliColors.slate950)
                Spacer()
                if let date {
                    Text(date, format: .dateTime.month().day().hour().minute())
                        .font(ObliTypography.mono(10))
                        .foregroundStyle(ObliColors.slate400)
                }
            }
            if !text.isEmpty {
                Text(text)
                    .font(ObliTypography.body(14))
                    .foregroundStyle(ObliColors.slate800)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(attachments) { attachment in
                AttachmentChip(
                    attachment: attachment,
                    isLoading: loadingAttachmentID == attachment.id,
                    action: { onTapAttachment(attachment) }
                )
            }
        }
        .padding(ObliSpacing.md)
        .background(isQuestion ? ObliColors.amberLight : ObliColors.slate100)
        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
    }
}

/// A tappable file the office sent back — opens in QuickLook when fetched.
private struct AttachmentChip: View {
    var attachment: RFIResponseAttachment
    var isLoading: Bool
    var action: () -> Void

    private var icon: String {
        if attachment.isPDF { return "doc.richtext" }
        if attachment.isImage { return "photo" }
        return "paperclip"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: ObliSpacing.sm) {
                if isLoading {
                    ProgressView().controlSize(.small).tint(ObliColors.blueprintBlue)
                } else {
                    Image(systemName: attachment.viewable ? icon : "clock")
                        .foregroundStyle(attachment.viewable ? ObliColors.blueprintBlue : ObliColors.slate400)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(attachment.displayName)
                        .font(ObliTypography.body(13, weight: .medium))
                        .foregroundStyle(attachment.viewable ? ObliColors.slate800 : ObliColors.slate600)
                        .lineLimit(1)
                    if !attachment.viewable {
                        Text("Processing on Procore")
                            .font(ObliTypography.mono(10))
                            .foregroundStyle(ObliColors.slate400)
                    }
                }
                Spacer(minLength: 0)
                if attachment.viewable {
                    Image(systemName: "eye")
                        .font(.system(size: 13))
                        .foregroundStyle(ObliColors.slate400)
                }
            }
            .padding(.horizontal, ObliSpacing.md)
            .frame(minHeight: ObliSpacing.tapTarget)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
        .buttonStyle(.plain)
        .disabled(isLoading || !attachment.viewable)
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
        // Surface a failure if there is one; otherwise the Procore number once
        // submitted. Retry counts are internal noise — don't show them.
        if latestSyncJob?.state == .failed, let lastError = latestSyncJob?.lastError, !lastError.isEmpty {
            return lastError
        }
        if let number = rfi.procoreNumber {
            return "Procore \(number)"
        }
        return latestSyncJob?.payloadSummary ?? rfi.idempotencyKey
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

    // Plain-English title — the field user shouldn't have to parse internal op
    // names or "Fetch Procore status for …" payload strings.
    private var friendlyTitle: String {
        switch job.operation {
        case .createRFI: return "Submitted to Procore"
        case .updateRFI: return "Pushed your edits"
        case .uploadAttachment: return "Uploaded a photo"
        case .logRFINote: return "Sent your comment"
        case .fetchStatus: return "Checked for office updates"
        case .syncTranscript: return "Synced transcript"
        }
    }

    private var friendlyState: String {
        switch job.state {
        case .succeeded: "Done"
        case .running: "In progress"
        case .queued: "Waiting"
        case .failed: "Failed"
        case .conflict: "Needs review"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ObliBadge(title: friendlyState, tone: stateTone, showsDot: true)
                Spacer()
                Text(job.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(ObliTypography.mono(11))
                    .foregroundStyle(ObliColors.slate600)
            }

            Text(friendlyTitle)
                .font(ObliTypography.body(13, weight: .medium))
                .foregroundStyle(ObliColors.slate800)

            if let lastError = job.lastError, !lastError.isEmpty, job.state == .failed {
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
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: ObliSpacing.sm) {
            Label {
                Text(label)
                    .font(ObliTypography.body(13))
                    .foregroundStyle(ObliColors.slate600)
            } icon: {
                if let icon {
                    Image(systemName: icon).foregroundStyle(ObliColors.slate400)
                }
            }
            Spacer()
            Text(value.isEmpty ? "Not set" : value)
                .font(ObliTypography.mono(12, weight: .medium))
                .foregroundStyle(ObliColors.slate800)
                .multilineTextAlignment(.trailing)
        }
    }
}
