import SwiftUI

struct RecordingView: View {
    enum Result {
        case cancel
        case saved(transcript: String, durationSeconds: Double, audioPath: String, waveformSamples: [Double])
    }

    var project: Project
    var audioRecorderService: AudioRecorderService
    var onDone: (Result) -> Void
    @State private var seconds = 0
    @State private var timer: Timer?
    @State private var session: RecordingSession?
    @State private var isStarting = true
    @State private var permissionDenied = false
    @State private var recordingError: String?
    @State private var showCancelConfirmation = false
    @State private var waveformSamples: [Double] = Array(repeating: 0.18, count: 30)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    if session == nil {
                        stopTimer()
                        onDone(.cancel)
                    } else {
                        showCancelConfirmation = true
                    }
                } label: {
                    Label("Cancel", systemImage: "xmark")
                        .font(ObliTypography.body(14, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                Spacer()

                HStack(spacing: 8) {
                    Circle()
                        .fill(ObliColors.brickRed)
                        .frame(width: 9, height: 9)
                    Text("REC")
                        .font(ObliTypography.mono(13, weight: .semibold))
                        .foregroundStyle(ObliColors.brickRed)
                }
            }
            .padding(ObliSpacing.lg)

            Spacer()

            if permissionDenied {
                RecoveryMessage(
                    icon: "mic.slash",
                    title: "Microphone access is off",
                    message: "Turn on microphone access in Settings, then come back to capture the note."
                )
            } else if let recordingError {
                RecoveryMessage(
                    icon: "exclamationmark.triangle",
                    title: "Recording could not start",
                    message: recordingError
                )
            } else if isStarting {
                ProgressView("Preparing microphone")
                    .font(ObliTypography.body(15, weight: .medium))
                    .foregroundStyle(ObliColors.slate600)
            } else {
                Text(durationText)
                    .font(ObliTypography.mono(58, weight: .semibold))
                    .foregroundStyle(ObliColors.slate950)
                    .monospacedDigit()
            }

            WaveformView(bars: 30, color: ObliColors.amber, height: 68, seed: seconds, samples: waveformSamples, isLive: true)
                .padding(.vertical, ObliSpacing.xl)
                .opacity(session == nil ? 0.35 : 1)

            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                Text("AUDIO")
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)

                Text("Recording locally")
                    .font(ObliTypography.body(18))
                    .foregroundStyle(ObliColors.slate950)
                    .lineSpacing(5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                    .stroke(ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))
            .padding(ObliSpacing.lg)

            Spacer()

            VStack(spacing: ObliSpacing.md) {
                VoiceButton(isRecording: true, size: 82) {
                    stopAndSave()
                }
                .disabled(session == nil)
                .opacity(session == nil ? 0.45 : 1)

                Text("Tap to stop")
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)
            }
            .padding(.bottom, ObliSpacing.xl)
        }
        .background(ObliColors.slate50.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .task {
            await startRecording()
        }
        .onDisappear(perform: stopTimer)
        .alert("Discard recording?", isPresented: $showCancelConfirmation) {
            Button("Keep recording", role: .cancel) {}
            Button("Discard", role: .destructive) {
                stopTimer()
                onDone(.cancel)
            }
        } message: {
            Text("Audio has started recording. Discarding will leave this note out of the RFI draft.")
        }
    }

    private var durationText: String {
        let minutes = seconds / 60
        let seconds = seconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            seconds += 1
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func startRecording() async {
        guard session == nil else { return }
        isStarting = true
        let granted = await audioRecorderService.requestMicrophoneAccess()
        guard granted else {
            isStarting = false
            permissionDenied = true
            return
        }

        do {
            session = try await audioRecorderService.startRecording(projectID: project.localID)
            isStarting = false
            startTimer()
            observeMeterLevels()
        } catch {
            isStarting = false
            recordingError = error.localizedDescription
        }
    }

    private func observeMeterLevels() {
        Task {
            let updates = await audioRecorderService.meterLevelUpdates()
            for await level in updates {
                waveformSamples.append(level.normalized)
                if waveformSamples.count > 30 {
                    waveformSamples.removeFirst(waveformSamples.count - 30)
                }
            }
        }
    }

    private func stopAndSave() {
        guard let session else { return }
        stopTimer()

        Task {
            let fileURL = try? await audioRecorderService.stopRecording(session: session)
            onDone(.saved(
                transcript: "",
                durationSeconds: max(Double(seconds), 5),
                audioPath: fileURL?.path ?? session.fileURL.path,
                waveformSamples: waveformSamples
            ))
        }
    }
}

private struct RecoveryMessage: View {
    var icon: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: ObliSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(ObliColors.brickRed)

            Text(title)
                .font(ObliTypography.title())
                .foregroundStyle(ObliColors.slate950)

            Text(message)
                .font(ObliTypography.body(14))
                .foregroundStyle(ObliColors.slate600)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(ObliSpacing.xl)
    }
}
