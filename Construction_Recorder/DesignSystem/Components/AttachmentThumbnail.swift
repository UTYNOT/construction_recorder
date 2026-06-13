import SwiftUI
import ImageIO
import UniformTypeIdentifiers

/// Renders the actual attachment image from disk (downsampled off the main
/// thread), falling back to a type-appropriate glyph for PDFs, while loading,
/// or on failure. Previously every attachment row drew a static "photo" glyph,
/// so jobsite photos never appeared in review/edit/detail.
struct AttachmentThumbnail: View {
    var localFilePath: String
    var thumbnailPath: String?
    var mimeType: String
    var size: CGFloat = 48

    @State private var image: UIImage?
    @State private var didFail = false

    private var isPDF: Bool {
        mimeType.contains("pdf") || localFilePath.lowercased().hasSuffix(".pdf")
    }

    var body: some View {
        RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
            .fill(ObliColors.slate100)
            .frame(width: size, height: size)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
                } else {
                    Image(systemName: isPDF ? "doc.richtext" : "photo")
                        .foregroundStyle(ObliColors.slate400)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
            .task(id: thumbnailPath ?? localFilePath) {
                guard !isPDF, image == nil, !didFail else { return }
                // Re-anchor by filename if the absolute path went stale (reinstall).
                let path = AttachmentPaths.resolvedURL(for: thumbnailPath ?? localFilePath).path
                let maxPixel = max(size * 3, 144) // retina-friendly
                if let loaded = await Self.loadDownsampled(path: path, maxPixel: maxPixel) {
                    image = loaded
                } else {
                    didFail = true
                }
            }
    }

    /// Downsamples via ImageIO so large jobsite photos don't decode at full size.
    static func loadDownsampled(path: String, maxPixel: CGFloat) async -> UIImage? {
        await Task.detached(priority: .userInitiated) { () -> UIImage? in
            let url = URL(fileURLWithPath: path)
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            ]
            guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
            return UIImage(cgImage: cg)
        }.value
    }
}
