import AppKit
import Observation
import QuartzCore
import SwiftUI

/// Works out where the hat should sit on whatever pointer is showing.
///
/// On the standard arrow the hat perches on the slanted edge. On any other
/// pointer (the text I-beam, the pointing hand, a crosshair) it sits upright
/// on the pointer's topmost point. `NSCursor.currentSystem` is public API and
/// needs no permission; it is only read while a hat is showing.
@Observable
final class PointerShapeDetector: Polled {
    private(set) var placement = HatPlacement.arrow

    private static let minimumInterval: CFTimeInterval = 0.15
    /// How far an upright hat sinks onto the top of the pointer, in points.
    private static let sink: CGFloat = 1.5

    private struct ShapeKey: Hashable {
        let width, height, hotX, hotY: Int

        init(_ cursor: NSCursor) {
            width = Int((cursor.image.size.width * 4).rounded())
            height = Int((cursor.image.size.height * 4).rounded())
            hotX = Int((cursor.hotSpot.x * 4).rounded())
            hotY = Int((cursor.hotSpot.y * 4).rounded())
        }
    }

    @ObservationIgnored private let arrowKey = ShapeKey(NSCursor.arrow)
    @ObservationIgnored private var cache: [ShapeKey: HatPlacement] = [:]
    @ObservationIgnored private var lastPoll: CFTimeInterval = 0

    func poll() {
        let now = CACurrentMediaTime()
        guard now - lastPoll >= Self.minimumInterval else { return }
        lastPoll = now

        let next = currentPlacement()
        if next != placement { placement = next }
    }

    private func currentPlacement() -> HatPlacement {
        guard let cursor = NSCursor.currentSystem else { return .arrow }
        let key = ShapeKey(cursor)
        if key == arrowKey { return .arrow }
        if let known = cache[key] { return known }

        let computed = Self.uprightPlacement(for: cursor)
        if cache.count >= 64 { cache.removeAll() }
        cache[key] = computed
        return computed
    }

    /// An upright hat centred on the highest solid part of the pointer image.
    static func uprightPlacement(for cursor: NSCursor) -> HatPlacement {
        let size = cursor.image.size
        let scale: CGFloat = 2
        // Used when the image can't be read: straight above the hotspot.
        let fallback = HatPlacement(offset: CGSize(width: 0, height: -cursor.hotSpot.y), tilt: .zero)
        let width = Int((size.width * scale).rounded()), height = Int((size.height * scale).rounded())
        guard width > 0, height > 0, width <= 512, height <= 512,
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let image = cursor.image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { return fallback }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return fallback }

        // Bitmap memory starts with the top row. Shadows are faint, so a high
        // alpha threshold finds the pointer itself.
        func solidSpan(row: Int) -> ClosedRange<Int>? {
            var first = -1, last = -1
            for x in 0..<width where data[(row * width + x) * 4 + 3] > 160 {
                if first < 0 { first = x }
                last = x
            }
            return first < 0 ? nil : first...last
        }

        guard let top = (0..<height).first(where: { solidSpan(row: $0) != nil }) else { return fallback }
        // Centre on the span a point or so below the very top, which is
        // steadier than a single row of pixels.
        let probe = min(top + Int(scale * 1.5), height - 1)
        let span = solidSpan(row: probe) ?? solidSpan(row: top) ?? 0...0
        let centreX = CGFloat(span.lowerBound + span.upperBound + 1) / 2 / scale
        let topY = CGFloat(top) / scale
        return HatPlacement(
            offset: CGSize(width: centreX - cursor.hotSpot.x, height: topY - cursor.hotSpot.y + sink),
            tilt: .zero)
    }
}
