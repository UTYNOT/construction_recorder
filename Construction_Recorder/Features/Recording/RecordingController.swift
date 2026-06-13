import Foundation
import Observation

/// Owns the live recording state (session, timer, metering) so capture can run
/// inline on the Record tab — no jarring screen change — and be reused by the
/// "Record more" flow. Recording starts only on an explicit `start()`, so the
/// waveform is shown idle first.
@MainActor
@Observable
final class RecordingController {
    enum Phase: Equatable {
        case idle
        case preparing
        case recording
        case permissionDenied
        case failed(String)
    }

    struct Capture {
        let transcript: String
        let durationSeconds: Double
        let audioPath: String
        let waveformSamples: [Double]
    }

    private(set) var phase: Phase = .idle
    private(set) var seconds = 0
    private(set) var waveformSamples: [Double] = Array(repeating: 0.18, count: 30)

    private let service: AudioRecorderService
    private let projectID: UUID
    private var session: RecordingSession?
    private var timer: Timer?
    private var meterTask: Task<Void, Never>?

    init(service: AudioRecorderService, projectID: UUID) {
        self.service = service
        self.projectID = projectID
    }

    var isRecording: Bool { phase == .recording }

    var durationText: String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    func start() async {
        guard session == nil else { return }
        phase = .preparing
        guard await service.requestMicrophoneAccess() else {
            phase = .permissionDenied
            return
        }
        do {
            let newSession = try await service.startRecording(projectID: projectID)
            session = newSession
            seconds = 0
            phase = .recording
            startTimer()
            observeMeterLevels()
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Stops recording and returns the captured audio, or nil if not recording.
    func stop() async -> Capture? {
        guard let session else { return nil }
        stopTimer()
        meterTask?.cancel()
        let fileURL = try? await service.stopRecording(session: session)
        let capture = Capture(
            transcript: "",
            durationSeconds: max(Double(seconds), 1),
            audioPath: fileURL?.path ?? session.fileURL.path,
            waveformSamples: waveformSamples
        )
        reset()
        return capture
    }

    /// Discards an in-progress recording without producing a capture.
    func cancel() async {
        if let session {
            _ = try? await service.stopRecording(session: session)
        }
        stopTimer()
        meterTask?.cancel()
        reset()
    }

    private func reset() {
        session = nil
        seconds = 0
        waveformSamples = Array(repeating: 0.18, count: 30)
        phase = .idle
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.seconds += 1 }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func observeMeterLevels() {
        meterTask?.cancel()
        meterTask = Task { [weak self] in
            guard let self else { return }
            let updates = await self.service.meterLevelUpdates()
            for await level in updates {
                if Task.isCancelled { break }
                self.waveformSamples.append(level.normalized)
                if self.waveformSamples.count > 30 {
                    self.waveformSamples.removeFirst(self.waveformSamples.count - 30)
                }
            }
        }
    }
}
