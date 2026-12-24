import SwiftUI

/// One flat-coloured piece of a hat.
nonisolated struct HatLayer: Sendable {
    let path: Path
    let color: Color
}

/// The drawings. Every hat is a short stack of flat shapes in a 100 × 100
/// square, y pointing down, with the part that rests on the pointer along the
/// bottom edge. No outlines, two or three tones each, so they stay readable
/// at pointer size.
nonisolated enum HatArtwork {
    /// Side of the square every hat is drawn in.
    static let side: CGFloat = 100

    static func layers(for hat: Hat) -> [HatLayer] { all[hat] ?? [] }

    private static let all: [Hat: [HatLayer]] =
        Dictionary(uniqueKeysWithValues: Hat.allCases.map { ($0, build($0)) })

    private static func build(_ hat: Hat) -> [HatLayer] {
        switch hat {
        case .crown:
            let gold = rgb(0xF2B93B), deep = rgb(0xC98B1E), pale = rgb(0xFFE08A)
            return [
                HatLayer(path: poly((14, 74), (7, 36), (30, 56), (50, 20), (70, 56), (93, 36), (86, 74)), color: gold),
                HatLayer(path: union(dot(7, 34, 7), dot(50, 18, 7), dot(93, 34, 7)), color: gold),
                HatLayer(path: box(12, 69, 76, 23, r: 5), color: deep),
                HatLayer(path: box(12, 68, 76, 5, r: 2.5), color: pale),
            ]

        case .beret:
            let red = rgb(0xE0394A), deep = rgb(0xA8212F)
            return [
                HatLayer(path: box(53, 22, 6, 14, r: 3), color: deep),
                HatLayer(path: box(26, 70, 48, 22, r: 8), color: deep),
                HatLayer(path: oval(50, 55, 45, 23).applying(rotation(-9, around: 50, 55)), color: red),
            ]

        case .wizard:
            let purple = rgb(0x8250F0), deep = rgb(0x5B2FC4), gold = rgb(0xFFD23F)
            let cone = Path { p in
                p.move(to: pt(19, 84))
                p.addQuadCurve(to: pt(61, 6), control: pt(36, 38))
                p.addQuadCurve(to: pt(81, 84), control: pt(65, 40))
                p.closeSubpath()
            }
            return [
                HatLayer(path: cone, color: purple),
                HatLayer(path: cone.intersection(box(0, 64, 100, 12)), color: gold),
                HatLayer(path: oval(50, 83, 46, 9), color: deep),
                HatLayer(path: star(52, 44, outer: 10, inner: 4.4), color: gold),
            ]

        case .topHat:
            let slate = rgb(0x46536E), deep = rgb(0x323D54), orange = rgb(0xFF9F0A)
            return [
                HatLayer(path: box(24, 14, 52, 72, r: 6), color: slate),
                HatLayer(path: box(24, 58, 52, 15), color: orange),
                HatLayer(path: box(6, 80, 88, 12, r: 6), color: deep),
            ]

        case .headphones:
            let slate = rgb(0x46536E), blue = rgb(0x2FA8E6), deep = rgb(0x1C7FB8)
            let arc = Path { p in
                p.addArc(center: pt(50, 58), radius: 35, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            }
            return [
                HatLayer(path: arc.strokedPath(StrokeStyle(lineWidth: 10, lineCap: .round)), color: slate),
                HatLayer(path: union(box(4, 48, 24, 44, r: 10), box(72, 48, 24, 44, r: 10)), color: blue),
                HatLayer(path: union(box(24, 55, 8, 30, r: 4), box(68, 55, 8, 30, r: 4)), color: deep),
            ]

        case .partyHat:
            let pink = rgb(0xFF4F8B), yellow = rgb(0xFFD23F), teal = rgb(0x2ED3C6)
            let cone = poly((20, 86), (50, 12), (80, 86))
            let stripes = union(poly((0, 70), (100, 44), (100, 56), (0, 82)),
                                poly((0, 40), (100, 14), (100, 26), (0, 52)))
            return [
                HatLayer(path: cone, color: pink),
                HatLayer(path: cone.intersection(stripes), color: yellow),
                HatLayer(path: box(14, 80, 72, 12, r: 6), color: teal),
                HatLayer(path: dot(50, 13, 10), color: yellow),
            ]

        case .hardHat:
            let yellow = rgb(0xFFCB1F), deep = rgb(0xE3A008)
            return [
                HatLayer(path: oval(50, 78, 36, 50).intersection(box(0, 0, 100, 78)), color: yellow),
                HatLayer(path: box(43, 22, 14, 56, r: 6), color: deep),
                HatLayer(path: box(5, 72, 90, 15, r: 7.5), color: deep),
            ]

        case .nightcap:
            let indigo = rgb(0x5E5CE6), cuff = rgb(0xF1EEFF), yellow = rgb(0xFFD23F)
            let body = Path { p in
                p.move(to: pt(16, 80))
                p.addQuadCurve(to: pt(60, 16), control: pt(18, 28))
                p.addQuadCurve(to: pt(91, 52), control: pt(93, 12))
                p.addQuadCurve(to: pt(70, 44), control: pt(82, 40))
                p.addQuadCurve(to: pt(84, 80), control: pt(86, 58))
                p.closeSubpath()
            }
            return [
                HatLayer(path: body, color: indigo),
                HatLayer(path: box(10, 72, 80, 20, r: 9), color: cuff),
                HatLayer(path: dot(89, 57, 9.5), color: yellow),
            ]

        case .beanie:
            let green = rgb(0x34C759), deep = rgb(0x238B3E), pale = rgb(0xE1F7E6)
            return [
                HatLayer(path: dot(50, 22, 11), color: pale),
                HatLayer(path: oval(50, 74, 35, 46).intersection(box(0, 0, 100, 74)), color: green),
                HatLayer(path: box(10, 66, 80, 26, r: 9), color: deep),
            ]

        case .cap:
            let blue = rgb(0x1E88FF), deep = rgb(0x0B5FD0), pale = rgb(0xEAF3FF)
            return [
                HatLayer(path: oval(42, 90, 34, 50).intersection(box(0, 0, 100, 90)), color: blue),
                HatLayer(path: box(44, 78, 54, 12, r: 6), color: deep),
                HatLayer(path: dot(42, 40, 5), color: pale),
            ]

        case .cowboy:
            let tan = rgb(0xB9803F), band = rgb(0x6B4220), brim = rgb(0x9A6630)
            let top = Path { p in
                p.move(to: pt(27, 80))
                p.addLine(to: pt(30, 34))
                p.addQuadCurve(to: pt(50, 36), control: pt(40, 20))
                p.addQuadCurve(to: pt(70, 34), control: pt(60, 20))
                p.addLine(to: pt(73, 80))
                p.closeSubpath()
            }
            let curl = Path { p in
                p.move(to: pt(2, 60))
                p.addQuadCurve(to: pt(98, 60), control: pt(50, 110))
                p.addQuadCurve(to: pt(2, 60), control: pt(50, 86))
                p.closeSubpath()
            }
            return [
                HatLayer(path: top, color: tan),
                HatLayer(path: top.intersection(box(0, 60, 100, 11)), color: band),
                HatLayer(path: curl, color: brim),
            ]

        case .chef:
            let white = rgb(0xF8F6F0), band = rgb(0xC9D1DC)
            return [
                HatLayer(path: union(dot(30, 38, 20), dot(50, 29, 23), dot(70, 38, 20), box(26, 40, 48, 40)), color: white),
                HatLayer(path: box(24, 66, 52, 26, r: 5), color: band),
            ]

        case .graduation:
            let slate = rgb(0x46536E), deep = rgb(0x323D54), gold = rgb(0xFFD23F)
            let skull = Path { p in
                p.move(to: pt(24, 50))
                p.addLine(to: pt(76, 50))
                p.addLine(to: pt(76, 78))
                p.addQuadCurve(to: pt(24, 78), control: pt(50, 98))
                p.closeSubpath()
            }
            let cord = Path { p in
                p.move(to: pt(50, 43))
                p.addLine(to: pt(86, 49))
                p.addLine(to: pt(86, 72))
            }
            return [
                HatLayer(path: skull, color: deep),
                HatLayer(path: poly((50, 20), (98, 43), (50, 66), (2, 43)), color: slate),
                HatLayer(path: cord.strokedPath(StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)), color: gold),
                HatLayer(path: union(box(81, 68, 10, 18, r: 4), dot(50, 43, 4.5)), color: gold),
            ]

        case .viking:
            let steel = rgb(0x93A1B8), deep = rgb(0x6C7A93), horn = rgb(0xF3E7CC), rivet = rgb(0xDDE4EE)
            let leftHorn = Path { p in
                p.move(to: pt(17, 60))
                p.addQuadCurve(to: pt(5, 12), control: pt(-3, 40))
                p.addQuadCurve(to: pt(33, 46), control: pt(13, 36))
                p.closeSubpath()
            }
            let mirror = CGAffineTransform(translationX: 100, y: 0).scaledBy(x: -1, y: 1)
            return [
                HatLayer(path: union(leftHorn, leftHorn.applying(mirror)), color: horn),
                HatLayer(path: oval(50, 80, 34, 48).intersection(box(0, 0, 100, 80)), color: steel),
                HatLayer(path: union(box(45, 32, 10, 48), box(11, 72, 78, 19, r: 6)), color: deep),
                HatLayer(path: union(dot(27, 81.5, 3.6), dot(50, 81.5, 3.6), dot(73, 81.5, 3.6)), color: rivet),
            ]
        }
    }

    // MARK: - Drawing helpers

    private static func rgb(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 0xFF) / 255,
              green: Double((hex >> 8) & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255)
    }

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static func poly(_ points: (CGFloat, CGFloat)...) -> Path {
        Path { p in
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            p.closeSubpath()
        }
    }

    private static func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: r)
    }

    private static func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
        oval(x, y, radius, radius)
    }

    private static func oval(_ x: CGFloat, _ y: CGFloat, _ radiusX: CGFloat, _ radiusY: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - radiusX, y: y - radiusY, width: radiusX * 2, height: radiusY * 2))
    }

    private static func union(_ paths: Path...) -> Path {
        Path { p in paths.forEach { p.addPath($0) } }
    }

    private static func rotation(_ degrees: CGFloat, around x: CGFloat, _ y: CGFloat) -> CGAffineTransform {
        CGAffineTransform(translationX: x, y: y)
            .rotated(by: degrees * .pi / 180)
            .translatedBy(x: -x, y: -y)
    }

    private static func star(_ x: CGFloat, _ y: CGFloat, outer: CGFloat, inner: CGFloat) -> Path {
        Path { p in
            let points = (0..<10).map { index -> CGPoint in
                let radius = index.isMultiple(of: 2) ? outer : inner
                let angle = CGFloat(index) * .pi / 5 - .pi / 2
                return CGPoint(x: x + radius * cos(angle), y: y + radius * sin(angle))
            }
            p.addLines(points)
            p.closeSubpath()
        }
    }
}
