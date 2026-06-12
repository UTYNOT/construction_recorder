import SwiftUI

struct WaveformView: View {
    var bars: Int = 18
    var color: Color = ObliColors.amber
    var height: CGFloat = 34
    var seed: Int = 4

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<bars, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
                    .frame(width: 4, height: barHeight(index))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    private func barHeight(_ index: Int) -> CGFloat {
        let value = ((index * 7) + seed) % 13
        let ratio = 0.25 + (CGFloat(value) / 12 * 0.75)
        return max(6, height * ratio)
    }
}
