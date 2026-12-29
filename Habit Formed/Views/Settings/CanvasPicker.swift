import SwiftUI

/// Settings → Look: the landscapes as small wallpapers, then the plain
/// canvases as swatches. One choice across both rails.
struct CanvasPicker: View {
    @Binding var selection: AppCanvas

    @Environment(\.dayPart) private var dayPart

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SwatchRail(items: AppCanvas.scenes, selection: $selection, name: \.displayName, size: CGSize(width: 84, height: 112)) { canvas in
                CanvasLookView(look: canvas.look(at: dayPart))
                    .overlay(alignment: .bottom) {
                        if let scene = canvas.scene {
                            Image(scene.imageName(at: dayPart))
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                // Leading, where every landscape has its
                                // landmark.
                                .frame(width: 84, height: 82, alignment: .leading)
                        }
                    }
            }
            SwatchRail(items: AppCanvas.colors, selection: $selection, name: \.displayName) { canvas in
                CanvasLookView(look: canvas.look)
            }
        }
    }
}
