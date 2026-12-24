import SwiftUI

/// Where a hat rests on the pointer and how far it leans.
nonisolated struct HatPlacement: Equatable, Sendable {
    /// From the pointer's hotspot to the hat's bottom-centre, in points.
    /// x is right, y is down.
    var offset: CGSize
    var tilt: Angle

    /// On the standard arrow the hat perches on the slanted right edge, just
    /// below the tip, leaning with the edge. Measured against the real arrow
    /// image: the edge runs at about 45° from the tip to (9, 9).
    static let arrow = HatPlacement(offset: CGSize(width: 4.6, height: 3.7), tilt: .degrees(41))
}

nonisolated enum OverlayLayout {
    /// Side of the transparent panel. The hotspot sits at its centre, with
    /// room on every side for the largest hat on any pointer shape plus the
    /// overshoot of the pop-in and the shadow.
    static let panelSide: CGFloat = 96

    /// Where the panel goes for a cursor position (AppKit global coordinates,
    /// y up), and how far its content has to move to stay on the pointer.
    ///
    /// The panel is always kept wholly inside the pointer's screen: a window
    /// that hangs over onto a neighbouring display can end up drawn there
    /// instead. Near an edge the content shifts inside the panel by `shift`,
    /// so the hat stays exactly on the pointer and is simply cut off at the
    /// edge of the screen, as the pointer itself is.
    static func panelFrame(cursor: CGPoint, screen: CGRect) -> (origin: CGPoint, shift: CGSize) {
        let ideal = CGPoint(x: (cursor.x - panelSide / 2).rounded(), y: (cursor.y - panelSide / 2).rounded())
        guard screen.width >= panelSide, screen.height >= panelSide else { return (ideal, .zero) }
        let origin = CGPoint(x: min(max(ideal.x, screen.minX), screen.maxX - panelSide),
                             y: min(max(ideal.y, screen.minY), screen.maxY - panelSide))
        return (origin, CGSize(width: ideal.x - origin.x, height: ideal.y - origin.y))
    }
}

extension View {
    /// Puts a hat in its resting pose inside a square of `side` points whose
    /// centre is the pointer's hotspot.
    func perched(size: CGFloat, placement: HatPlacement, in side: CGFloat = OverlayLayout.panelSide) -> some View {
        frame(width: size, height: size, alignment: .bottom)
            .rotationEffect(placement.tilt, anchor: .bottom)
            .offset(x: placement.offset.width, y: placement.offset.height - size / 2)
            .frame(width: side, height: side)
    }
}
