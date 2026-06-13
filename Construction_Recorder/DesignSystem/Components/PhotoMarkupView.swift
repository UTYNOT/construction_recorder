import SwiftUI
import PencilKit

/// A quick photo markup editor — draw on a jobsite photo (e.g. circle the area in
/// question) before it becomes RFI evidence, so the request reads clearly. Built
/// on PencilKit; the drawing is flattened onto the original-resolution image on save.
struct PhotoMarkupView: View {
    let image: UIImage
    var onSave: (UIImage) -> Void
    var onCancel: () -> Void

    @State private var canvas = PKCanvasView()
    @State private var inkColor: Color = .red

    // Red first — circling is the common case.
    private let palette: [Color] = [.red, Color(ObliColors.amber), Color(ObliColors.blueprintBlue), .black, .white]

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let fit = Self.aspectFitSize(image.size, in: geo.size)
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: fit.width, height: fit.height)
                    MarkupCanvas(canvas: canvas, color: UIColor(inkColor))
                        .frame(width: fit.width, height: fit.height)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.black)
            .navigationTitle("Mark up photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(composited()) }
                        .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom) { toolbar }
        }
    }

    private var toolbar: some View {
        HStack(spacing: ObliSpacing.lg) {
            ForEach(Array(palette.enumerated()), id: \.offset) { _, color in
                Button {
                    inkColor = color
                } label: {
                    Circle()
                        .fill(color)
                        .frame(width: 26, height: 26)
                        .overlay(
                            Circle().stroke(inkColor == color ? ObliColors.slate950 : ObliColors.slate200, lineWidth: inkColor == color ? 3 : 1)
                        )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Button {
                canvas.undoManager?.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward").font(.system(size: 18))
            }
            .buttonStyle(.plain)
            .foregroundStyle(ObliColors.slate800)

            Button {
                canvas.drawing = PKDrawing()
            } label: {
                Image(systemName: "trash").font(.system(size: 18))
            }
            .buttonStyle(.plain)
            .foregroundStyle(ObliColors.brickRed)
        }
        .padding(.horizontal, ObliSpacing.lg)
        .frame(minHeight: 56)
        .background(.regularMaterial)
    }

    /// Flatten the drawing onto the original image at full resolution.
    private func composited() -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        let drawing = canvas.drawing.image(from: canvas.bounds, scale: UIScreen.main.scale)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
            drawing.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    static func aspectFitSize(_ size: CGSize, in bounds: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }
}

private struct MarkupCanvas: UIViewRepresentable {
    let canvas: PKCanvasView
    var color: UIColor

    func makeUIView(context: Context) -> PKCanvasView {
        canvas.drawingPolicy = .anyInput // finger works in the simulator + on-site
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.tool = PKInkingTool(.pen, color: color, width: 10)
        return canvas
    }

    func updateUIView(_ view: PKCanvasView, context: Context) {
        view.tool = PKInkingTool(.pen, color: color, width: 10)
    }
}
