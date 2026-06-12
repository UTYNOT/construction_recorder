import SwiftUI

struct LoginView: View {
    @Environment(\.openURL) private var openURL
    @State private var isConnecting = false
    @State private var statusMessage = "Connect your Procore account to load projects and send RFIs through Obli."
    var authService: AuthService
    var onOAuthStarted: (ProcoreOAuthStart) -> Void
    var onSignIn: (AuthSession) -> Void
    var onAuthFailed: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: ObliSpacing.xl) {
            Spacer()

            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(ObliColors.slate950)
                        .frame(width: 66, height: 66)

                    Image("ObliMark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 42, height: 42)
                }

                Text("Obli")
                    .font(ObliTypography.display(42))
                    .foregroundStyle(ObliColors.slate950)

                Text("Voice in, RFI out. Nothing lost. Nothing submitted blindly.")
                    .font(ObliTypography.body(18, weight: .medium))
                    .foregroundStyle(ObliColors.slate600)
                    .lineSpacing(4)
            }

            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                HStack(spacing: ObliSpacing.sm) {
                    Image(systemName: "building.2")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ObliColors.blueprintBlue)
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                        .background(ObliColors.blueprintBlue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))

                    VStack(alignment: .leading, spacing: 3) {
                        Text("PROCORE ACCOUNT")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)
                        Text("OAuth opens in your browser. Obli stores the app session in Keychain.")
                            .font(ObliTypography.body(14))
                            .foregroundStyle(ObliColors.slate600)
                            .lineSpacing(3)
                    }
                }

                if isConnecting {
                    ProgressView()
                        .tint(ObliColors.slate600)
                }
            }

            ObliButton(
                title: isConnecting ? "Connecting" : "Connect to Procore",
                systemImage: "arrow.up.right.square",
                isDisabled: isConnecting
            ) {
                startOAuth()
            }

            Text(statusMessage)
                .font(ObliTypography.body(13))
                .foregroundStyle(ObliColors.slate600)
                .lineSpacing(3)

            Spacer()
        }
        .padding(ObliSpacing.xl)
    }
}

#Preview {
    LoginView(authService: FakeAuthService(), onOAuthStarted: { _ in }, onSignIn: { _ in }, onAuthFailed: { _ in })
}

private extension LoginView {
    func startOAuth() {
        isConnecting = true
        statusMessage = "Opening Procore sign-in."
        Task {
            do {
                let start = try await authService.startProcoreOAuth()
                onOAuthStarted(start)

                if start.authorizationURL.scheme == "obli" {
                    let session = try await authService.completeProcoreOAuth(callbackURL: start.authorizationURL)
                    await MainActor.run {
                        isConnecting = false
                        statusMessage = "Procore connected."
                        onSignIn(session)
                    }
                } else {
                    await MainActor.run {
                        openURL(start.authorizationURL)
                        statusMessage = "Finish sign-in in Procore, then return to Obli."
                    }
                }
            } catch {
                await MainActor.run {
                    isConnecting = false
                    let message = error.localizedDescription
                    statusMessage = message
                    onAuthFailed(message)
                }
            }
        }
    }
}
