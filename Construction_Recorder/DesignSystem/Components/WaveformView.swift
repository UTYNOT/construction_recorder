import SwiftUI

struct WaveformView: View {
    var bars: Int = 18
    var color: Color = ObliColors.amber
    var height: CGFloat = 34
    var seed: Int = 4
    var samples: [Double] = []
    var isLive = false

    var body: some View {
        let normalizedHeights = Self.normalizedBarRatios(samples: samples, bars: bars)
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<bars, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
                    .frame(width: 4, height: barHeight(index, normalizedHeights: normalizedHeights))
                    .animation(
                        isLive ? .easeInOut(duration: 0.12) : .default,
                        value: barHeight(index, normalizedHeights: normalizedHeights)
                    )
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    private func barHeight(_ index: Int, normalizedHeights: [Double]) -> CGFloat {
        if !normalizedHeights.isEmpty {
            let ratio = CGFloat(normalizedHeights[index])
            return max(5, height * ratio)
        }

        let value = ((index * 7) + seed) % 13
        let ratio = 0.25 + (CGFloat(value) / 12 * 0.75)
        return max(6, height * ratio)
    }

    static func normalizedBarRatios(samples: [Double], bars: Int, floor: Double = 0.18) -> [Double] {
        guard bars > 0, !samples.isEmpty else { return [] }

        let clampedSamples = samples.map { min(1, max(0, $0)) }
        let count = clampedSamples.count
        var bucketed: [Double] = []
        bucketed.reserveCapacity(bars)

        for index in 0..<bars {
            let start = Int((Double(index) / Double(bars)) * Double(count))
            let end = max(start + 1, Int((Double(index + 1) / Double(bars)) * Double(count)))
            let safeEnd = min(count, end)
            let values = clampedSamples[start..<safeEnd]
            let average = values.reduce(0, +) / Double(values.count)
            bucketed.append(average)
        }

        return bucketed.enumerated().map { index, current in
            let previous = bucketed[max(0, index - 1)]
            let next = bucketed[min(bucketed.count - 1, index + 1)]
            let smoothed = (previous + current * 2 + next) / 4
            return floor + smoothed * (1 - floor)
        }
    }
}
