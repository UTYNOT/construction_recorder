import SwiftUI

struct ObliTag: View {
    var title: String
    var systemImage: String?

    var body: some View {
        Label {
            Text(title)
                .font(ObliTypography.mono(11, weight: .medium))
        } icon: {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
            }
        }
        .foregroundStyle(ObliColors.slate600)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(ObliColors.slate100)
        .overlay(
            Capsule()
                .stroke(ObliColors.slate200, lineWidth: 1)
        )
        .clipShape(Capsule())
    }
}
