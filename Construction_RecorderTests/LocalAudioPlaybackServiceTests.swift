import Foundation
import Testing
@testable import Construction_Recorder

struct LocalAudioPlaybackServiceTests {
    @Test func playsShortWAVFileToCompletion() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("obli-playback-test.wav")
        try makeSilentWAV(durationSeconds: 0.12).write(to: url)

        let service = LocalAudioPlaybackService()

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                try await service.play(url: url)
            }
            group.addTask {
                try await Task.sleep(for: .seconds(2))
                throw AudioPlaybackTestError.timedOut
            }

            try await group.next()
            group.cancelAll()
        }
    }

    private func makeSilentWAV(durationSeconds: Double, sampleRate: Int = 8_000) -> Data {
        let sampleCount = Int(durationSeconds * Double(sampleRate))
        let dataSize = sampleCount * 2
        var data = Data()

        data.append(contentsOf: "RIFF".utf8)
        data.appendUInt32LE(UInt32(36 + dataSize))
        data.append(contentsOf: "WAVEfmt ".utf8)
        data.appendUInt32LE(16)
        data.appendUInt16LE(1)
        data.appendUInt16LE(1)
        data.appendUInt32LE(UInt32(sampleRate))
        data.appendUInt32LE(UInt32(sampleRate * 2))
        data.appendUInt16LE(2)
        data.appendUInt16LE(16)
        data.append(contentsOf: "data".utf8)
        data.appendUInt32LE(UInt32(dataSize))
        data.append(Data(repeating: 0, count: dataSize))

        return data
    }
}

private enum AudioPlaybackTestError: Error {
    case timedOut
}

private extension Data {
    mutating func appendUInt16LE(_ value: UInt16) {
        append(UInt8(value & 0xff))
        append(UInt8((value >> 8) & 0xff))
    }

    mutating func appendUInt32LE(_ value: UInt32) {
        append(UInt8(value & 0xff))
        append(UInt8((value >> 8) & 0xff))
        append(UInt8((value >> 16) & 0xff))
        append(UInt8((value >> 24) & 0xff))
    }
}
