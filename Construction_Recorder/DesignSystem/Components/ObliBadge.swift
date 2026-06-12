import SwiftUI

struct ObliBadge: View {
    enum Tone {
        case amber
        case green
        case red
        case yellow
        case blue
        case slate
    }

    var title: String
    var tone: Tone = .slate
    var showsDot = true

    private var color: Color {
        switch tone {
        case .amber: ObliColors.amber
        case .green: ObliColors.fieldGreen
        case .red: ObliColors.brickRed
        case .yellow: ObliColors.cautionYellow
        case .blue: ObliColors.blueprintBlue
        case .slate: ObliColors.slate600
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            if showsDot {
                Circle()
                    .fill(color)
                    .frame(width: 7, height: 7)
            }

            Text(title)
                .font(ObliTypography.mono(11, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
        .accessibilityLabel(title)
    }
}
