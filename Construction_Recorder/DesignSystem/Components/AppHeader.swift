import SwiftUI

struct AppHeader<Trailing: View>: View {
    var title: String
    var subtitle: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: ObliSpacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(ObliTypography.title(22))
                    .foregroundStyle(ObliColors.slate950)

                Text(subtitle)
                    .font(ObliTypography.mono(12))
                    .foregroundStyle(ObliColors.slate600)
            }

            Spacer()
            trailing
        }
        .padding(.horizontal, ObliSpacing.lg)
        .padding(.top, ObliSpacing.md)
        .padding(.bottom, ObliSpacing.lg)
        .background(ObliColors.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ObliColors.slate200)
                .frame(height: 1)
        }
    }
}

extension AppHeader where Trailing == EmptyView {
    init(title: String, subtitle: String) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = EmptyView()
    }
}
