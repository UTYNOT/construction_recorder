import SwiftUI

struct ProjectFeedView: View {
    enum Action {
        case startRecording
        case openRFI(RFI)
        case openSettings
        case changeProject
    }

    var project: Project
    var rfis: [RFI]
    var syncState: SyncStrip.State
    var onAction: (Action) -> Void

    var body: some View {
        VStack(spacing: 0) {
            AppHeader(title: "Obli", subtitle: "\(project.code) · \(project.name)") {
                HStack(spacing: ObliSpacing.sm) {
                    Button {
                        onAction(.changeProject)
                    } label: {
                        Image(systemName: "building.2")
                            .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ObliColors.slate600)
                    .background(ObliColors.slate100)
                    .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))

                    Button {
                        onAction(.openSettings)
                    } label: {
                        Image(systemName: "gearshape")
                            .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ObliColors.slate600)
                    .background(ObliColors.slate100)
                    .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
                }
            }

            ScrollView {
                VStack(spacing: ObliSpacing.lg) {
                    SyncStrip(state: syncState)

                    CapturePanel {
                        onAction(.startRecording)
                    }

                    VStack(alignment: .leading, spacing: ObliSpacing.md) {
                        Text("ACTIVE")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)

                        ForEach(rfis.filter { $0.status != .closed && $0.status != .responded }) { rfi in
                            Button {
                                onAction(.openRFI(rfi))
                            } label: {
                                RFICardView(rfi: rfi)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(ObliSpacing.lg)
                .padding(.bottom, ObliSpacing.xl)
            }
        }
    }
}

private struct CapturePanel: View {
    var onCapture: () -> Void

    var body: some View {
        VStack(spacing: ObliSpacing.lg) {
            VoiceButton(isRecording: false, size: 118, action: onCapture)

            VStack(spacing: 6) {
                Text("Tap to capture")
                    .font(ObliTypography.title())
                    .foregroundStyle(ObliColors.slate950)

                Text("Speak what you see. Obli saves the note locally before any sync.")
                    .font(ObliTypography.body(14))
                    .foregroundStyle(ObliColors.slate600)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            HStack {
                Image(systemName: "mic")
                Text("\"North stair, rebar conflict at grid C4...\"")
                    .lineLimit(1)
                Spacer()
                ObliBadge(title: "RFI", tone: .amber, showsDot: false)
            }
            .font(ObliTypography.body(12))
            .foregroundStyle(ObliColors.slate600)
            .padding(ObliSpacing.md)
            .background(ObliColors.slate100)
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
        .frame(maxWidth: .infinity)
        .padding(ObliSpacing.xl)
        .background(ObliColors.surface)
        .overlay(
            RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                .stroke(ObliColors.slate200, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))
    }
}
