import AVFoundation
import Foundation

final class LocalAudioRecorderService: NSObject, AudioRecorderService, @unchecked Sendable {
    private var recorder: AVAudioRecorder?

    func requestMicrophoneAccess() async -> Bool {
        await withCheckedContinuation { continuation in
            if #available(iOS 17.0, *) {
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            } else {
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    func startRecording(projectID: UUID) async throws -> RecordingSession {
        let fileURL = try makeRecordingURL(projectID: projectID)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.allowBluetoothHFP, .defaultToSpeaker])
        try session.setActive(true)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]

        let recorder = try AVAudioRecorder(url: fileURL, settings: settings)
        recorder.isMeteringEnabled = true
        recorder.record()
        self.recorder = recorder

        return RecordingSession(localID: UUID(), startedAt: Date(), fileURL: fileURL)
    }

    func stopRecording(session: RecordingSession) async throws -> URL {
        recorder?.stop()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return session.fileURL
    }

    private func makeRecordingURL(projectID: UUID) throws -> URL {
        let supportURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let voiceNotesURL = supportURL.appendingPathComponent("VoiceNotes", isDirectory: true)
        try FileManager.default.createDirectory(at: voiceNotesURL, withIntermediateDirectories: true)

        return voiceNotesURL.appendingPathComponent("\(projectID.uuidString)-\(UUID().uuidString).m4a")
    }
}
