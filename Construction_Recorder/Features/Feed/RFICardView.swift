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

                HStack(spacing: ObliSpacing.sm) {
                    ObliTag(title: rfi.location.isEmpty ? "No location" : rfi.location, systemImage: "mappin.and.ellipse")
                    ObliTag(title: rfi.specification.isEmpty ? "No spec" : rfi.specification, systemImage: "doc.text")
                }

                if !rfi.ballInCourt.isEmpty {
                    HStack {
                        Text("Ball in court")
                            .font(ObliTypography.body(12))
                            .foregroundStyle(ObliColors.slate600)
                        Spacer()
                        Text(rfi.ballInCourt)
                            .font(ObliTypography.body(13, weight: .semibold))
                            .foregroundStyle(ObliColors.slate800)
                    }
                }
            }
        }
    }
}
