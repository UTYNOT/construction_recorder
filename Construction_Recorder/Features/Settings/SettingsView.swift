import SwiftUI

struct SettingsView: View {
    var user: UserAccount?
    var authState: AuthConnectionState = .signedOut
    var sessionExpiresAt: Date?
    var onReconnect: () -> Void = {}
    var onSignOut: () -> Void = {}
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings")
                        .font(ObliTypography.title())
                    Text("Account and integration safety")
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(spacing: ObliSpacing.lg) {
                    ObliCard {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Connected account")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)

                            Text(user?.displayName ?? "No account connected")
                                .font(ObliTypography.title())

                            Text(user?.email ?? "Connect Procore to sync RFIs.")
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate600)
                        }
                    }

                    ObliCard(accent: ObliColors.blueprintBlue) {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            HStack {
                                Text("Procore")
                                    .font(ObliTypography.title())
                                Spacer()
                                ObliBadge(title: procoreBadge.title, tone: procoreBadge.tone)
                            }

                            Text(procoreStatusMessage)
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate600)
                                .lineSpacing(3)

                            if let sessionExpiresAt {
                                SettingRow(icon: "clock", title: "Session expires \(sessionExpiresAt.formatted(date: .abbreviated, time: .shortened))")
                            }

                            VStack(spacing: ObliSpacing.sm) {
                                ObliButton(
                                    title: reconnectTitle,
                                    systemImage: "arrow.triangle.2.circlepath",
                                    variant: .secondary,
                                    action: onReconnect
                                )

                                ObliButton(
                                    title: "Sign out",
                                    systemImage: "rectangle.portrait.and.arrow.right",
                                    variant: .destructive,
                                    action: onSignOut
                                )
                            }
                        }
                    }

                    ObliCard(accent: ObliColors.fieldGreen) {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Local-first safeguards")
                                .font(ObliTypography.title())
                            SettingRow(icon: "mic", title: "Audio saved before transcription")
                            SettingRow(icon: "wifi.slash", title: "Drafts work without signal")
                            SettingRow(icon: "key", title: "Tokens do not live in SwiftData")
                        }
                    }
                }
                .padding(ObliSpacing.lg)
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

private struct SettingRow: View {
    var icon: String
    var title: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(ObliTypography.body(14, weight: .medium))
            .foregroundStyle(ObliColors.slate800)
    }
}

private extension SettingsView {
    var procoreBadge: (title: String, tone: ObliBadge.Tone) {
        switch authState {
        case .connected:
            ("Connected", .green)
        case .connecting:
            ("Connecting", .yellow)
        case .expired:
            ("Expired", .yellow)
        case .failed:
            ("Login error", .red)
        case .disconnected:
            ("Disconnected", .slate)
        case .signedOut:
            ("Signed out", .slate)
        }
    }

    var procoreStatusMessage: String {
        switch authState {
        case .connected:
            "OAuth is connected. Obli sends RFIs, notes, attachments, and directory requests through the backend."
        case .connecting:
            "Procore sign-in is in progress."
        case .expired:
            "The saved session expired. Reconnect before sending RFIs to Procore."
        case .failed(let message):
            message
        case .disconnected:
            user?.lastAuthError ?? "Connect Procore before syncing field work."
        case .signedOut:
            "Connect Procore to load projects and sync RFIs."
        }
    }

    var reconnectTitle: String {
        switch authState {
        case .connected:
            "Reconnect"
        default:
            "Connect"
        }
    }
}
