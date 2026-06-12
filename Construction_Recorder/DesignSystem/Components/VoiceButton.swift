import SwiftUI

struct VoiceButton: View {
    var isRecording: Bool
    var size: CGFloat = 112
    var action: () -> Void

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
                }

                Circle()
                    .fill(fill)
                    .frame(width: size, height: size)
                    .shadow(color: fill.opacity(0.28), radius: 18, x: 0, y: 10)

                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: size * 0.34, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: size + 32, height: size + 32)
        }
        .buttonStyle(.plain)
        .frame(minWidth: ObliSpacing.tapTarget, minHeight: ObliSpacing.tapTarget)
        .accessibilityLabel(isRecording ? "Stop recording" : "Start recording")
    }
}
