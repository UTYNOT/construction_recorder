import SwiftUI

struct SyncStrip: View {
    enum State {
        case synced(Date?)
        case pending(Int)
        case offline
        case failed(String)
    }

    var state: State

    private var iconName: String {
        switch state {
        case .synced: "checkmark.circle"
        case .pending: "arrow.triangle.2.circlepath"
        case .offline: "wifi.slash"
        case .failed: "exclamationmark.triangle"
        }
    }

    private var color: Color {
        switch state {
        case .synced: ObliColors.fieldGreen
        case .pending: ObliColors.cautionYellow
        case .offline: ObliColors.slate600
        case .failed: ObliColors.brickRed
        }
    }

    private var text: String {
        switch state {
        case .synced(let date):
            if let date {
                "All RFIs synced to Procore · \(date.formatted(date: .omitted, time: .shortened))"
            } else {
                "All RFIs synced to Procore"
            }
        case .pending(let count):
            "\(count) item\(count == 1 ? "" : "s") ready to sync"
        case .offline:
            "No signal. Drafts stay saved on this device."
        case .failed(let message):
            message
        }
    }

    var body: some View {
        Label(text, systemImage: iconName)
            .font(ObliTypography.body(13, weight: .medium))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, ObliSpacing.md)
            .padding(.vertical, 10)
            .background(color.opacity(0.09))
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(color.opacity(0.22), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
    }
}
