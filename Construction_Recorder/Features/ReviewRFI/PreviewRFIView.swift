import SwiftUI

struct PreviewRFIView: View {
    enum Action {
        case backToReview
        case saveDraft
        case submit
    }

    var rfi: RFI
    var isNetworkReachable: Bool
    var isSubmitting = false
    var onAction: (Action) -> Void

    private var projectName: String {
        rfi.project?.name ?? "Project not set"
    }

    private var projectCode: String {
        rfi.project?.code ?? "No project code"
    }

    private var submitTitle: String {
        if isSubmitting {
            return "Queuing RFI..."
        }
        if !rfi.isProcoreDestinationReady {
            return "Sync project first"
        }
        return isNetworkReachable ? "Send to Procore" : "Queue for Procore"
    }

    private var submitIcon: String {
        if isSubmitting {
            return "hourglass"
        }
        if !rfi.isProcoreDestinationReady {
            return "exclamationmark.triangle"
        }
        return isNetworkReachable ? "paperplane.fill" : "tray.and.arrow.down"
    }

    private var canSubmit: Bool {
        rfi.isReadyForProcoreSubmit && !isSubmitting
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onAction(.backToReview)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Preview RFI")
                        .font(ObliTypography.title())
                    Text(projectName)
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
                ObliBadge(title: isNetworkReachable ? "Online" : "Offline", tone: isNetworkReachable ? .green : .amber)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: ObliSpacing.lg) {
                    ObliCard(accent: ObliColors.blueprintBlue) {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            HStack {
                                Label("Procore destination", systemImage: "building.2")
                                    .font(ObliTypography.mono(11, weight: .semibold))
                                    .foregroundStyle(ObliColors.slate600)
                                Spacer()
                                ObliBadge(
                                    title: rfi.isProcoreDestinationReady ? "Ready" : "Project sync needed",
                                    tone: rfi.isProcoreDestinationReady ? .green : .amber
                                )
                            }

                            ObliTag(title: projectCode, systemImage: "number")
                            PreviewRow(label: "Company ID", value: rfi.project?.procoreCompanyID ?? "Not synced")
                            PreviewRow(label: "Project ID", value: rfi.project?.procoreProjectID ?? "Not synced")
                            PreviewRow(label: "RFI manager", value: rfi.rfiManager)
                            PreviewRow(label: "Assignees", value: rfi.assignees)
                        }
                    }

                    ObliCard {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Subject")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)
                            Text(rfi.subject)
                                .font(ObliTypography.title(20))
                                .foregroundStyle(ObliColors.slate950)

                            Divider().overlay(ObliColors.slate200)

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
                            Text("Record fields")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)

                            PreviewRow(label: "Due date", value: rfi.dueDate?.formatted(date: .abbreviated, time: .omitted) ?? "Not set")
                            PreviewRow(label: "Location", value: rfi.location)
                            PreviewRow(label: "Spec section", value: rfi.specification)
                            PreviewRow(label: "Drawing", value: rfi.drawing)
                            PreviewRow(label: "Responsible contractor", value: rfi.responsibleContractor)
                            PreviewRow(label: "Cost impact", value: rfi.costImpact)
                            PreviewRow(label: "Schedule impact", value: rfi.scheduleImpact)
                        }
                    }

                    if !rfi.attachments.isEmpty {
                        ObliCard {
                            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                HStack {
                                    Label("Evidence", systemImage: "paperclip")
                                        .font(ObliTypography.mono(11, weight: .semibold))
                                        .foregroundStyle(ObliColors.slate600)
                                    Spacer()
                                    ObliBadge(title: "\(rfi.attachments.count)", tone: .blue)
                                }

                                ForEach(rfi.attachments) { attachment in
                                    PreviewAttachmentRow(attachment: attachment)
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

                                if rfi.aiContextAccepted, let relatedRecordID = rfi.aiContextRelatedRecordID {
                                    ObliTag(title: relatedRecordID, systemImage: "link")
                                }
                            }
                        }
                    }

                    ObliCard(accent: isNetworkReachable ? ObliColors.fieldGreen : ObliColors.cautionYellow) {
                        VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                            Text("Submit safety")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)
                            Text(submitSafetyText)
                                .font(ObliTypography.body(13))
                                .foregroundStyle(ObliColors.slate800)
                                .lineSpacing(3)
                            ObliTag(title: rfi.idempotencyKey, systemImage: "key")
                        }
                    }
                }
                .padding(ObliSpacing.lg)
                .padding(.bottom, 112)
            }

            VStack(spacing: ObliSpacing.sm) {
                ObliButton(title: submitTitle, systemImage: submitIcon, isDisabled: !canSubmit) {
                    onAction(.submit)
                }

                Button("Back to edit") {
                    onAction(.backToReview)
                }
                .font(ObliTypography.body(14, weight: .semibold))
                .foregroundStyle(ObliColors.slate600)
                .frame(minHeight: ObliSpacing.tapTarget)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var shouldShowContextCard: Bool {
        rfi.aiContextAccepted || !rfi.loggedNote.isEmpty
    }

    private var contextTitle: String {
        if !rfi.loggedNote.isEmpty && !rfi.aiContextAccepted {
            return "RFI note to log"
        }
        return "Accepted Procore context"
    }

    private var contextBody: String {
        if !rfi.loggedNote.isEmpty && !rfi.aiContextAccepted {
            return rfi.loggedNote
        }
        return rfi.aiContextSummary
    }

    private var submitSafetyText: String {
        if !rfi.isProcoreDestinationReady {
            return "\(rfi.procoreDestinationMissingSummary). Obli will not create or queue this RFI until the selected project is synced to Procore."
        }
        if isSubmitting {
            return "Obli is creating the local sync job for this RFI. The idempotency key below will be reused for retry."
        }
        return isNetworkReachable ? "Obli will create one Procore RFI using this local idempotency key." : "No signal. Obli will save this reviewed RFI and sync it when signal returns."
    }
}

private struct PreviewRow: View {
    var label: String
    var value: String

    var body: some View {
        HStack(alignment: .top, spacing: ObliSpacing.md) {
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

private struct PreviewAttachmentRow: View {
    var attachment: Attachment

    var body: some View {
        HStack(spacing: ObliSpacing.md) {
            RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                .fill(ObliColors.slate100)
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundStyle(ObliColors.slate400)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(URL(fileURLWithPath: attachment.localFilePath).lastPathComponent)
                    .font(ObliTypography.body(13, weight: .medium))
                    .foregroundStyle(ObliColors.slate800)
                    .lineLimit(1)

                Text(attachment.uploadState.rawValue)
                    .font(ObliTypography.mono(11))
                    .foregroundStyle(ObliColors.slate600)
            }

            Spacer()
        }
    }
}
