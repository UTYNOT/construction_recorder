import AVFoundation
import Foundation

final class LocalAudioRecorderService: NSObject, AudioRecorderService, @unchecked Sendable {
    private var recorder: AVAudioRecorder?
    private var meterContinuation: AsyncStream<RecordingMeterLevel>.Continuation?
    private var meterTask: Task<Void, Never>?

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
        guard recorder.record() else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw AudioRecorderError.recordingDidNotStart
        }
        self.recorder = recorder
        startMetering()

        return RecordingSession(localID: UUID(), startedAt: Date(), fileURL: fileURL)
    }

    func meterLevelUpdates() async -> AsyncStream<RecordingMeterLevel> {
        AsyncStream { continuation in
            meterContinuation = continuation
        }
    }

    func stopRecording(session: RecordingSession) async throws -> URL {
        stopMetering()
        recorder?.stop()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return session.fileURL
    }

    private func startMetering() {
        stopMetering()
        meterTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let recorder = self?.recorder else { break }
                recorder.updateMeters()
                let level = RecordingMeterLevel(
                    averagePower: recorder.averagePower(forChannel: 0),
                    peakPower: recorder.peakPower(forChannel: 0)
                )
                self?.meterContinuation?.yield(level)
                try? await Task.sleep(for: .milliseconds(80))
            }
        }
    }

    private func stopMetering() {
        meterTask?.cancel()
        meterTask = nil
        meterContinuation?.finish()
        meterContinuation = nil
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

enum AudioRecorderError: LocalizedError {
    case recordingDidNotStart

    var errorDescription: String? {
        "The microphone recording could not start."
    }
}
