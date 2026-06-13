import SwiftUI

/// Reusable capture surface driven by `RecordingController`. Shows a centered mic
/// over an idle waveform; tapping starts recording **in place** (live waveform +
/// timer), tapping again stops and yields the capture. Used inline on the Record
/// tab and full-screen for "Record more".
struct CaptureView: View {
    var controller: RecordingController
    var onCaptured: (RecordingController.Capture) -> Void

    var body: some View {
        VStack(spacing: ObliSpacing.lg) {
            statusArea
                .frame(maxWidth: .infinity)
                .frame(minHeight: 64)

            WaveformView(
                bars: 30,
                color: ObliColors.amber,
                height: 64,
                seed: controller.seconds,
                samples: controller.waveformSamples,
                isLive: controller.isRecording
            )
            .opacity(controller.isRecording ? 1 : 0.35)

            VStack(spacing: ObliSpacing.sm) {
                VoiceButton(isRecording: controller.isRecording, size: 104) {
                    Task { await toggle() }
                }
                .disabled(controller.phase == .preparing)

                Text(micCaption)
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)
            }
        }
    }

    @ViewBuilder
    private var statusArea: some View {
        switch controller.phase {
        case .recording:
            Text(controller.durationText)
                .font(ObliTypography.mono(52, weight: .semibold))
                .foregroundStyle(ObliColors.slate950)
                .monospacedDigit()
        case .preparing:
            ProgressView("Preparing microphone")
                .font(ObliTypography.body(15, weight: .medium))
                .foregroundStyle(ObliColors.slate600)
        case .permissionDenied:
            CaptureRecoveryMessage(
                icon: "mic.slash",
                title: "Microphone access is off",
                message: "Turn on microphone access in Settings, then come back to capture the note."
            )
        case .failed(let message):
            CaptureRecoveryMessage(
                icon: "exclamationmark.triangle",
                title: "Recording could not start",
                message: message
            )
        case .idle:
            Text("Describe the issue and your question")
                .font(ObliTypography.body(15, weight: .medium))
                .foregroundStyle(ObliColors.slate800)
                .multilineTextAlignment(.center)
                .padding(.horizontal, ObliSpacing.lg)
        }
    }

    private var micCaption: String {
        switch controller.phase {
        case .recording: "Tap to stop"
        case .preparing: "Starting…"
        default: "Tap to record"
        }
    }

    private func toggle() async {
        if controller.isRecording {
            if let capture = await controller.stop() {
                onCaptured(capture)
            }
        } else if controller.phase == .idle || isFailed {
            await controller.start()
        }
    }

    private var isFailed: Bool {
        if case .failed = controller.phase { return true }
        return false
    }
}

private struct CaptureRecoveryMessage: View {
    var icon: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: ObliSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(ObliColors.brickRed)
            Text(title)
                .font(ObliTypography.body(16, weight: .semibold))
                .foregroundStyle(ObliColors.slate950)
            Text(message)
                .font(ObliTypography.body(13))
                .foregroundStyle(ObliColors.slate600)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, ObliSpacing.lg)
    }
}
