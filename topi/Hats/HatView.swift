import SwiftUI

/// Draws one hat in the space it is given: square, centred, resting on the
/// bottom edge. The soft shadow is part of the drawing, so the hat reads on
/// light and dark backgrounds without an outline.
struct HatView: View {
    let hat: Hat
    var shadow = true

    var body: some View {
        Canvas { context, size in
            let unit = min(size.width, size.height) / HatArtwork.side
            let transform = CGAffineTransform(
                translationX: (size.width - HatArtwork.side * unit) / 2,
                y: size.height - HatArtwork.side * unit
            ).scaledBy(x: unit, y: unit)

            if shadow {
                context.addFilter(.shadow(color: .black.opacity(0.3), radius: 3 * unit, x: 0, y: 1.5 * unit))
            }
            context.drawLayer { layer in
                for piece in HatArtwork.layers(for: hat) {
                    layer.fill(piece.path.applying(transform), with: .color(piece.color))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
