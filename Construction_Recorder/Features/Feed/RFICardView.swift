import SwiftUI

struct RFICardView: View {
    var rfi: RFI

    private var badgeTone: ObliBadge.Tone {
        switch rfi.status {
        case .draft, .readyToSync: .amber
        case .syncing, .awaitingResponse, .inReview: .yellow
        case .synced, .responded, .closed: .green
        case .syncFailed: .red
        }
    }

    private var accentColor: Color {
        switch rfi.status {
        case .draft, .readyToSync: ObliColors.amber
        case .syncFailed: ObliColors.brickRed
        case .awaitingResponse, .syncing, .inReview: ObliColors.cautionYellow
        case .synced, .responded, .closed: ObliColors.fieldGreen
        }
    }

    var body: some View {
        ObliCard(accent: accentColor) {
            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                HStack {
                    ObliBadge(title: rfi.status.rawValue, tone: badgeTone)

                    if let number = rfi.procoreNumber {
                        Text(number)
                            .font(ObliTypography.mono(12, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)
                    }

                    Spacer()

                    Text(rfi.updatedAt, format: .relative(presentation: .named))
                        .font(ObliTypography.body(12))
                        .foregroundStyle(ObliColors.slate400)
                }

                Text(rfi.subject)
                    .font(ObliTypography.body(16, weight: .semibold))
                    .foregroundStyle(ObliColors.slate950)
                    .lineLimit(2)

                // Only surface details that exist — empty "No location / No spec"
                // chips were noise the field user scans past.
                if !rfi.location.isEmpty || !rfi.specification.isEmpty {
                    HStack(spacing: ObliSpacing.sm) {
                        if !rfi.location.isEmpty {
                            ObliTag(title: rfi.location, systemImage: "mappin.and.ellipse")
                        }
                        if !rfi.specification.isEmpty {
                            ObliTag(title: rfi.specification, systemImage: "doc.text")
                        }
                    }
                }

                if !rfi.ballInCourt.isEmpty {
                    Label(rfi.ballInCourt, systemImage: "person.fill")
                        .font(ObliTypography.body(13, weight: .medium))
                        .foregroundStyle(ObliColors.slate600)
                        .lineLimit(1)
                }

                // Let the field user see at a glance that the office replied and
                // whether they sent files back — no need to open the RFI.
                if responseAttachmentCount > 0 {
                    Label(
                        "\(responseAttachmentCount) file\(responseAttachmentCount == 1 ? "" : "s") from the office",
                        systemImage: "paperclip"
                    )
                    .font(ObliTypography.body(12, weight: .medium))
                    .foregroundStyle(ObliColors.blueprintBlue)
                }
            }
        }
    }

    private var responseAttachmentCount: Int {
        rfi.thread.filter { !$0.isQuestion }.reduce(0) { $0 + $1.attachments.count }
    }
}
