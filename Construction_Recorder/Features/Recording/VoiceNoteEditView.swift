import PhotosUI
import SwiftUI

struct VoiceNoteEditView: View {
    enum Action {
        case cancel
        case addPhoto(URL)
        case retryTranscription
        case recordMore
        case transcriptEdited
        case continueToReview
    }

    @Bindable var voiceNote: VoiceNote
    var attachmentStore: AttachmentStore
    var audioPlaybackService: AudioPlaybackService
    var isNetworkReachable: Bool = true
    var statusMessage: String?
    var onAction: (Action) -> Void
    @State private var isExtracting = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var attachmentErrorMessage: String?
    @State private var playbackErrorMessage: String?
    @State private var isPlaying = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onAction(.cancel)
                } label: {
                    Label("Back", systemImage: "chevron.left")
                        .labelStyle(.titleAndIcon)
                        .font(ObliTypography.body(15, weight: .medium))
                        .frame(minHeight: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)
                .accessibilityLabel("Back to feed")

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
                    if !isNetworkReachable {
                        SyncStrip(state: .offline)
                    }

                    if let statusMessage {
                        ObliCard(accent: ObliColors.cautionYellow) {
                            VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                                Label(statusMessage, systemImage: "exclamationmark.circle")
                                    .font(ObliTypography.body(14, weight: .medium))
                                    .foregroundStyle(ObliColors.slate600)

                                if statusMessage.hasPrefix("Transcription failed") || statusMessage.hasPrefix("OpenAI returned") {
                                    Button {
                                        onAction(.retryTranscription)
                                    } label: {
                                        Label("Retry transcription", systemImage: "arrow.clockwise")
                                            .font(ObliTypography.body(13, weight: .semibold))
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(ObliColors.amber)
                                    .frame(minHeight: ObliSpacing.tapTarget, alignment: .leading)
                                }
                            }
                        }
                    }

                    ObliCard {
                        HStack(spacing: ObliSpacing.md) {
                            Button {
                                togglePlayback()
                            } label: {
                                Circle()
                                    .fill(isPlaying ? ObliColors.brickRed : ObliColors.fieldGreen)
                                    .frame(width: 38, height: 38)
                                    .overlay(
                                        Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                                            .foregroundStyle(.white)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(isPlaying ? "Stop audio playback" : "Play audio")

                            WaveformView(
                                bars: 28,
                                color: ObliColors.amber,
                                height: 32,
                                seed: Int(voiceNote.durationSeconds),
                                samples: voiceNote.waveformSamples
                            )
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
                if isTranscribing {
                    HStack(spacing: ObliSpacing.sm) {
                        ProgressView().tint(ObliColors.amber)
                        Text("Transcribing…")
                            .font(ObliTypography.body(14, weight: .medium))
                            .foregroundStyle(ObliColors.slate600)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: ObliSpacing.tapTarget)
                } else {
                    if transcriptIsEmpty {
                        Text("No transcript yet. Record more, retry transcription, or type the issue and question above to continue.")
                            .font(ObliTypography.body(13))
                            .foregroundStyle(ObliColors.slate600)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    ObliButton(
                        title: "Record more",
                        systemImage: "mic.fill",
                        variant: .secondary,
                        isDisabled: isExtracting
                    ) {
                        onAction(.recordMore)
                    }

                    if shouldShowRetryTranscription {
                        ObliButton(
                            title: "Retry transcription",
                            systemImage: "arrow.clockwise",
                            variant: .secondary,
                            isDisabled: isExtracting || !hasAudio
                        ) {
                            onAction(.retryTranscription)
                        }
                    }

                    if shouldShowRFIReviewAction {
                        ObliButton(
                            title: isExtracting ? "Filling RFI fields" : "Continue to RFI review",
                            systemImage: "doc.text.magnifyingglass",
                            isDisabled: isExtracting || transcriptIsEmpty
                        ) {
                            isExtracting = true
                            onAction(.continueToReview)
                        }
                    }

                    if isExtracting {
                        ProgressView()
                            .tint(ObliColors.amber)
                    }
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
            // Editing the transcript should let the user re-attempt the RFI gate
            // (e.g. fixing "A302" -> "A301"); clears any stale "not an RFI" message.
            onAction(.transcriptEdited)
        }
        .onChange(of: statusMessage) {
            // Extraction was gated or failed upstream; re-enable the button.
            if statusMessage != nil {
                isExtracting = false
            }
        }
        .onDisappear {
            Task {
                await audioPlaybackService.stop()
                isPlaying = false
            }
        }
        .alert("Attachment failed", isPresented: attachmentErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(attachmentErrorMessage ?? "Obli could not save that attachment locally.")
        }
        .alert("Playback failed", isPresented: playbackErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(playbackErrorMessage ?? "Obli could not play that recording.")
        }
    }

    private var durationText: String {
        let total = Int(voiceNote.durationSeconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var transcriptIsEmpty: Bool {
        voiceNote.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isTranscribing: Bool {
        voiceNote.state == .transcribing
    }

    private var hasAudio: Bool {
        !(voiceNote.localAudioPath ?? "").isEmpty
    }

    private var shouldShowRetryTranscription: Bool {
        VoiceNoteActionPolicy.shouldShowRetryTranscription(
            transcript: voiceNote.transcript,
            statusMessage: statusMessage
        )
    }

    private var shouldShowRFIReviewAction: Bool {
        VoiceNoteActionPolicy.shouldShowRFIReviewAction(statusMessage: statusMessage)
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

    private var playbackErrorBinding: Binding<Bool> {
        Binding {
            playbackErrorMessage != nil
        } set: { isPresented in
            if !isPresented {
                playbackErrorMessage = nil
            }
        }
    }

    private func togglePlayback() {
        guard let localAudioPath = voiceNote.localAudioPath, !localAudioPath.isEmpty else {
            playbackErrorMessage = "This voice note does not have a saved audio file."
            return
        }

        Task {
            if isPlaying {
                await audioPlaybackService.stop()
                isPlaying = false
                return
            }

            do {
                isPlaying = true
                // play(url:) suspends until playback finishes or is stopped.
                try await audioPlaybackService.play(url: URL(fileURLWithPath: localAudioPath))
                isPlaying = false
            } catch {
                isPlaying = false
                playbackErrorMessage = error.localizedDescription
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

enum VoiceNoteActionPolicy {
    static func shouldShowRetryTranscription(transcript: String, statusMessage: String?) -> Bool {
        transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            statusMessage?.hasPrefix("Transcription failed") == true ||
            statusMessage?.hasPrefix("OpenAI returned") == true
    }

    static func shouldShowRFIReviewAction(statusMessage: String?) -> Bool {
        statusMessage?.hasPrefix("Obli did not find enough RFI detail") != true
    }
}
