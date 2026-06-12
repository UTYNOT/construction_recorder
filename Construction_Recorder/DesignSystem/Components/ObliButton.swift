import SwiftUI

struct ObliButton: View {
    enum Variant {
        case primary
        case secondary
        case destructive
    }

    var title: String
    var systemImage: String?
    var variant: Variant = .primary
    var isDisabled = false
    var action: () -> Void

    private var background: Color {
        switch variant {
        case .primary: ObliColors.amber
        case .secondary: ObliColors.surface
        case .destructive: ObliColors.brickRed
        }
    }

    private var foreground: Color {
        switch variant {
        case .primary: ObliColors.slate950
        case .secondary: ObliColors.slate800
        case .destructive: .white
        }
    }

    var body: some View {
        Button(action: action) {
            Label {
                Text(title)
                    .font(ObliTypography.body(15, weight: .semibold))
            } icon: {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: ObliSpacing.tapTarget)
            .foregroundStyle(foreground)
            .padding(.horizontal, ObliSpacing.lg)
            .background(background.opacity(isDisabled ? 0.45 : 1))
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(variant == .secondary ? ObliColors.slate200 : Color.clear, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
        .disabled(isDisabled)
        .buttonStyle(.plain)
    }
}
