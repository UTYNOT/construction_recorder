import PhotosUI
import SwiftUI
import UIKit

/// Reusable photo-evidence manager — add, mark up, preview, change, and delete
/// jobsite photos. Used identically on the voice note and the RFI review screen
/// (and read-only on detail), so evidence behaves the same everywhere instead of
/// being bolted onto the recording with no way to inspect or remove it.
///
/// Persistence (writing the image file) happens here because that needs the
/// `AttachmentStore`; model mutation stays with the caller via the callbacks, so
/// this view owns no SwiftData state.
struct AttachmentsEditor: View {
    var title: String = "PHOTOS / EVIDENCE"
    var attachments: [Attachment]
    /// Only needed when `allowsEditing` is true (writing picked/marked-up files).
    var attachmentStore: AttachmentStore?
    var projectID: UUID?
    /// When false (e.g. an already-submitted RFI), photos are preview-only.
    var allowsEditing: Bool = true
    var onAdd: (URL) -> Void = { _ in }
    var onReplace: (UUID, URL) -> Void = { _, _ in }
    var onDelete: (Attachment) -> Void = { _ in }

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var markupTarget: MarkupTarget?
    @State private var previewItem: PreviewItem?
    @State private var errorMessage: String?

    private enum MarkupTarget: Identifiable {
        case newPhoto(image: UIImage, originalData: Data)
        case existing(attachment: Attachment, image: UIImage)

        var id: String {
            switch self {
            case .newPhoto: "new-photo"
            case .existing(let attachment, _): attachment.localID.uuidString
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ObliSpacing.md) {
            HStack {
                Text(title)
                    .font(ObliTypography.mono(11, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)
                Spacer()
                if allowsEditing {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label("Add photo", systemImage: "camera")
                            .font(ObliTypography.body(13, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ObliColors.amber)
                    .frame(minHeight: ObliSpacing.tapTarget)
                }
            }

            if attachments.isEmpty {
                ObliCard {
                    Label(allowsEditing ? "No photos attached yet" : "No photos", systemImage: "paperclip")
                        .font(ObliTypography.body(14, weight: .medium))
                        .foregroundStyle(ObliColors.slate600)
                }
            } else {
                ForEach(attachments) { attachment in
                    row(for: attachment)
                }
            }
        }
        .onChange(of: selectedPhotoItem) { _, _ in
            Task { await loadPickedPhoto() }
        }
        .fullScreenCover(item: $markupTarget) { target in
            switch target {
            case .newPhoto(let image, let originalData):
                PhotoMarkupView(image: image) { edited in
                    markupTarget = nil
                    Task { await attachImage(edited, fallbackData: originalData) }
                } onCancel: {
                    markupTarget = nil
                    Task { await attachOriginalData(originalData) }
                }
            case .existing(let attachment, let image):
                PhotoMarkupView(image: image) { edited in
                    markupTarget = nil
                    Task { await replaceImage(attachment, with: edited) }
                } onCancel: { markupTarget = nil }
            }
        }
        .sheet(item: $previewItem) { item in
            QuickLookPreview(url: item.url).ignoresSafeArea()
        }
        .alert("Photo problem", isPresented: errorBinding) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Obli could not handle that photo.")
        }
    }

    private func row(for attachment: Attachment) -> some View {
        ObliCard {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    previewAttachment(attachment)
                } label: {
                    HStack(spacing: ObliSpacing.md) {
                        AttachmentThumbnail(
                            localFilePath: attachment.localFilePath,
                            thumbnailPath: attachment.thumbnailPath,
                            mimeType: attachment.mimeType
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Jobsite photo")
                                .font(ObliTypography.body(14, weight: .semibold))
                                .foregroundStyle(ObliColors.slate800)
                            Text(attachment.uploadState.rawValue)
                                .font(ObliTypography.mono(11))
                                .foregroundStyle(ObliColors.slate600)
                        }
                        Spacer()
                    }
                }
                .buttonStyle(.plain)

                if allowsEditing {
                    Button { openMarkupForExisting(attachment) } label: {
                        Image(systemName: "pencil.tip.crop.circle")
                            .font(.system(size: 20))
                            .foregroundStyle(ObliColors.blueprintBlue)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Mark up photo")

                    Button(role: .destructive) { onDelete(attachment) } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 18))
                            .foregroundStyle(ObliColors.brickRed)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete photo")
                } else {
                    Image(systemName: "eye")
                        .font(.system(size: 16))
                        .foregroundStyle(ObliColors.slate400)
                }
            }
        }
    }

    // MARK: - Actions

    private func previewAttachment(_ attachment: Attachment) {
        previewItem = PreviewItem(id: attachment.localID.uuidString, url: AttachmentPaths.resolvedURL(for: attachment.localFilePath))
    }

    private func openMarkupForExisting(_ attachment: Attachment) {
        let url = AttachmentPaths.resolvedURL(for: attachment.localFilePath)
        guard let image = UIImage(contentsOfFile: url.path) else {
            errorMessage = "Obli could not open that photo to edit."
            return
        }
        markupTarget = .existing(attachment: attachment, image: image)
    }

    private func loadPickedPhoto() async {
        guard let selectedPhotoItem else { return }
        defer { self.selectedPhotoItem = nil }
        do {
            guard let data = try await selectedPhotoItem.loadTransferable(type: Data.self) else {
                errorMessage = "The selected photo did not provide image data."
                return
            }
            if let image = UIImage(data: data) {
                markupTarget = .newPhoto(image: image, originalData: data)
            } else {
                await attachOriginalData(data)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func attachImage(_ image: UIImage, fallbackData: Data?) async {
        guard let data = image.jpegData(compressionQuality: 0.9) ?? fallbackData else {
            errorMessage = "Obli could not encode that photo."
            return
        }
        await persist(data, then: onAdd)
    }

    private func attachOriginalData(_ data: Data) async {
        await persist(data, then: onAdd)
    }

    private func replaceImage(_ attachment: Attachment, with image: UIImage) async {
        guard let data = image.jpegData(compressionQuality: 0.9) else { return }
        await persist(data) { url in onReplace(attachment.localID, url) }
    }

    private func persist(_ data: Data, then completion: (URL) -> Void) async {
        guard let attachmentStore, let projectID else {
            errorMessage = "Obli could not find the project to save this photo."
            return
        }
        do {
            let url = try await attachmentStore.persistAttachmentData(data, suggestedExtension: "jpg", projectID: projectID)
            completion(url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding { errorMessage != nil } set: { if !$0 { errorMessage = nil } }
    }
}
