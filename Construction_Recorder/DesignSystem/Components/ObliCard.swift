import SwiftUI

struct ObliCard<Content: View>: View {
    var accent: Color?
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 0) {
            if let accent {
                accent
                    .frame(width: 3)
            }

            content
                .padding(ObliSpacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ObliColors.surface)
        .overlay(
            RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                .stroke(ObliColors.slate200, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))
        .shadow(color: ObliColors.slate950.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}
