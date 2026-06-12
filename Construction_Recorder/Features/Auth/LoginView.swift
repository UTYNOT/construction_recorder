import SwiftUI

struct LoginView: View {
    @State private var displayName = "Sam Carter"
    var onSignIn: (UserAccount) -> Void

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
                Text("DISPLAY NAME")
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)

                TextField("Name", text: $displayName)
                    .font(ObliTypography.body(16, weight: .medium))
                    .textFieldStyle(.plain)
                    .frame(minHeight: ObliSpacing.tapTarget)
                    .padding(.horizontal, ObliSpacing.md)
                    .background(ObliColors.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                            .stroke(ObliColors.slate200, lineWidth: 1)
                    )
            }

            ObliButton(title: "Continue", systemImage: "arrow.right") {
                let user = UserAccount(
                    authProvider: "Mock",
                    displayName: displayName,
                    email: "sam.carter@example.com",
                    procoreUserID: "U-204",
                    procoreCompanyID: "C-117"
                )
                onSignIn(user)
            }

            Text("Procore connection is mocked in this build. Tokens stay server-side in the launch architecture.")
                .font(ObliTypography.body(13))
                .foregroundStyle(ObliColors.slate600)
                .lineSpacing(3)

            Spacer()
        }
        .padding(ObliSpacing.xl)
    }
}

#Preview {
    LoginView { _ in }
}
