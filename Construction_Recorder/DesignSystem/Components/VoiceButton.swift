import SwiftUI

struct VoiceButton: View {
    var isRecording: Bool
    var size: CGFloat = 112
    var action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    private var fill: Color {
        isRecording ? ObliColors.brickRed : ObliColors.fieldGreen
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                if isRecording {
                    Circle()
                        .stroke(fill.opacity(0.25), lineWidth: 14)
                        .frame(width: size + 26, height: size + 26)
                        .scaleEffect(isPulsing ? 1.08 : 1)
                        .opacity(isPulsing ? 0.65 : 1)
                }

                Circle()
                    .fill(fill)
                    .frame(width: size, height: size)
                    // Neutral depth shadow — a colored glow read as a stray green
                    // "highlight" bleeding into the surrounding card.
                    .shadow(color: ObliColors.slate950.opacity(0.18), radius: 12, x: 0, y: 6)

                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: size * 0.34, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: size + 32, height: size + 32)
        }
        .buttonStyle(PressScaleButtonStyle())
        .frame(minWidth: ObliSpacing.tapTarget, minHeight: ObliSpacing.tapTarget)
        .accessibilityLabel(isRecording ? "Stop recording" : "Start recording")
        .onAppear {
            startPulseIfNeeded()
        }
        .onChange(of: isRecording) {
            startPulseIfNeeded()
        }
    }

    private func startPulseIfNeeded() {
        guard isRecording, !reduceMotion else {
            isPulsing = false
            return
        }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
            isPulsing = true
        }
    }
}

private struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
