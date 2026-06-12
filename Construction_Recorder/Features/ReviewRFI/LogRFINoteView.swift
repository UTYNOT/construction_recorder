import SwiftUI

struct LogRFINoteView: View {
    @Bindable var rfi: RFI
    var onSave: (String) -> Void
    var onCancel: () -> Void
    var isPostSubmit = false
    @State private var noteText: String

    init(rfi: RFI, isPostSubmit: Bool = false, onSave: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.rfi = rfi
        self.isPostSubmit = isPostSubmit
        self.onSave = onSave
        self.onCancel = onCancel
        _noteText = State(initialValue: rfi.loggedNote.isEmpty ? "AI context did not match field conditions. Log this as a field RFI note for manager review." : rfi.loggedNote)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onCancel()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Log RFI note")
                        .font(ObliTypography.title())
                    Text(subtitle)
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
                VStack(alignment: .leading, spacing: ObliSpacing.lg) {
                    ObliCard(accent: ObliColors.blueprintBlue) {
                        VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                            Text("Context Obli found")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)
                            Text(rfi.aiContextSummary.isEmpty ? "No Procore context found yet." : rfi.aiContextSummary)
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate800)
                                .lineSpacing(3)
                        }
                    }

                    VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                        Text("NOTE")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)

                        TextEditor(text: $noteText)
                            .font(ObliTypography.body(16))
                            .frame(minHeight: 180)
                            .padding(ObliSpacing.sm)
                            .scrollContentBackground(.hidden)
                            .background(ObliColors.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                                    .stroke(ObliColors.slate200, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
                    }
                }
                .padding(ObliSpacing.lg)
            }

            ObliButton(title: saveTitle, systemImage: "square.and.pencil") {
                onSave(noteText)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var subtitle: String {
        isPostSubmit ? "Queue this to Procore when signal is available" : "Use this when AI context is not right"
    }

    private var saveTitle: String {
        isPostSubmit ? "Queue note to Procore" : "Save note to draft"
    }
}
