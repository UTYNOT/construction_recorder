import PhotosUI
import SwiftUI

struct VoiceNoteEditView: View {
    enum Action {
        case cancel
        case addPhoto(URL)
        case continueToReview
    }

    @Bindable var voiceNote: VoiceNote
    var attachmentStore: AttachmentStore
    var onAction: (Action) -> Void
    @State private var isExtracting = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var attachmentErrorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onAction(.cancel)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Voice note")
                        .font(ObliTypography.title())
                    Text("Saved locally · \(durationText)")
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
                ObliBadge(title: voiceNote.state.rawValue, tone: .green)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: ObliSpacing.lg) {
                    SyncStrip(state: .offline)

                    ObliCard {
                        HStack(spacing: ObliSpacing.md) {
                            Circle()
                                .fill(ObliColors.fieldGreen)
                                .frame(width: 38, height: 38)
                                .overlay(Image(systemName: "play.fill").foregroundStyle(.white))

                            WaveformView(bars: 28, color: ObliColors.amber, height: 32, seed: Int(voiceNote.durationSeconds))
                            Spacer()
                            Text(durationText)
                                .font(ObliTypography.mono(12, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)
                        }
                    }

                    VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                        Text("TRANSCRIPT")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)

                        TextEditor(text: $voiceNote.transcript)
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

                    VStack(alignment: .leading, spacing: ObliSpacing.md) {
                        HStack {
                            Text("ATTACHMENTS")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)
                            Spacer()
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                Label("Add photo", systemImage: "camera")
                                    .font(ObliTypography.body(13, weight: .semibold))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(ObliColors.amber)
                            .frame(minHeight: ObliSpacing.tapTarget)
                        }

                        if voiceNote.attachments.isEmpty {
                            ObliCard {
                                Label("No photos attached yet", systemImage: "paperclip")
                                    .font(ObliTypography.body(14, weight: .medium))
                                    .foregroundStyle(ObliColors.slate600)
                            }
                        } else {
                            ForEach(voiceNote.attachments) { attachment in
                                ObliCard(accent: ObliColors.fieldGreen) {
                                    HStack {
                                        Image(systemName: "photo")
                                            .foregroundStyle(ObliColors.fieldGreen)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Jobsite photo")
                                                .font(ObliTypography.body(14, weight: .semibold))
                                            Text(attachment.uploadState.rawValue)
                                                .font(ObliTypography.mono(11))
                                                .foregroundStyle(ObliColors.slate600)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(ObliSpacing.lg)
                .padding(.bottom, 90)
            }

            VStack(spacing: ObliSpacing.sm) {
                ObliButton(
                    title: isExtracting ? "Filling RFI fields" : "Continue to RFI review",
                    systemImage: "doc.text.magnifyingglass",
                    isDisabled: isExtracting
                ) {
                    isExtracting = true
                    onAction(.continueToReview)
                }

                if isExtracting {
                    ProgressView()
                        .tint(ObliColors.amber)
                }
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }
        }
        .navigationBarBackButtonHidden(true)
        .task(id: selectedPhotoItem) {
            await persistSelectedPhoto()
        }
        .onChange(of: voiceNote.transcript) {
            voiceNote.updatedAt = Date()
            voiceNote.state = .draft
        }
        .alert("Attachment failed", isPresented: attachmentErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(attachmentErrorMessage ?? "Obli could not save that attachment locally.")
        }
    }

    private var durationText: String {
        let total = Int(voiceNote.durationSeconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var attachmentErrorBinding: Binding<Bool> {
        Binding {
            attachmentErrorMessage != nil
        } set: { isPresented in
            if !isPresented {
                attachmentErrorMessage = nil
            }
        }
    }

    private func persistSelectedPhoto() async {
        guard let selectedPhotoItem else { return }

        do {
            guard let data = try await selectedPhotoItem.loadTransferable(type: Data.self) else {
                attachmentErrorMessage = "The selected photo did not provide image data."
                return
            }
            guard let projectID = voiceNote.project?.localID else { return }
            let localURL = try await attachmentStore.persistAttachmentData(data, suggestedExtension: "jpg", projectID: projectID)
            onAction(.addPhoto(localURL))
            self.selectedPhotoItem = nil
        } catch {
            attachmentErrorMessage = error.localizedDescription
        }
    }
}
