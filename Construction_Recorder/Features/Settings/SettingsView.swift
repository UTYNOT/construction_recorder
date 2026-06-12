import SwiftUI

struct SettingsView: View {
    var user: UserAccount?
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

                            Text(user?.displayName ?? "Mock user")
                                .font(ObliTypography.title())

                            Text(user?.email ?? "sam.carter@example.com")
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
                                ObliBadge(title: "Mocked", tone: .blue)
                            }

                            Text("OAuth, directory lookup, RFI creation, and attachments stay behind the Obli backend in the launch architecture.")
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate600)
                                .lineSpacing(3)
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
