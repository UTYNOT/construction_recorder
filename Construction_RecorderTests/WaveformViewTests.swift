import Testing
@testable import Construction_Recorder

struct WaveformViewTests {
    @Test func normalizedRatiosStayInDisplayRange() {
        let ratios = WaveformView.normalizedBarRatios(samples: [-1, 0, 0.5, 1, 2], bars: 8)

        #expect(ratios.count == 8)
        #expect(ratios.allSatisfy { $0 >= 0.18 && $0 <= 1 })
    }

    @Test func louderSamplesProduceTallerBars() {
        let quiet = WaveformView.normalizedBarRatios(samples: Array(repeating: 0.1, count: 12), bars: 6)
        let loud = WaveformView.normalizedBarRatios(samples: Array(repeating: 0.9, count: 12), bars: 6)
        let quietAverage = quiet.reduce(0, +) / Double(quiet.count)
        let loudAverage = loud.reduce(0, +) / Double(loud.count)

        #expect(loudAverage > quietAverage)
    }

    @Test func emptySamplesUseSeededFallback() {
        let ratios = WaveformView.normalizedBarRatios(samples: [], bars: 6)

        #expect(ratios.isEmpty)
    }
}
