import Foundation
import Testing
@testable import Construction_Recorder

// Real AVAudioRecorder + a shared AVAudioSession: must not run concurrently with
// other tests or it flakes under parallel execution (passes in isolation).
@Suite(.serialized)
struct LocalAudioRecorderServiceTests {
    @Test func recordsAudioFileAndEmitsMeteringStream() async throws {
        let service = LocalAudioRecorderService()
        let session = try await service.startRecording(projectID: UUID())

        let meteringTask = Task<RecordingMeterLevel?, Never> {
            let updates = await service.meterLevelUpdates()
            for await level in updates {
                return level
            }
            return nil
        }

        try await Task.sleep(for: .milliseconds(250))
        let fileURL = try await service.stopRecording(session: session)
        let meterLevel = await meteringTask.value

        let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
        let fileSize = try #require(attributes[.size] as? NSNumber)

        #expect(fileSize.intValue > 0)
        #expect(fileURL.pathExtension == "m4a")
        #expect(meterLevel != nil)
    }
}
