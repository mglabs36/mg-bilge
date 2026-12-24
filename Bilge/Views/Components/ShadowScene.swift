import SwiftUI

/// Alt yarısı şeritlerle kesilen güneş.
struct SunDisc: View {
    let color: Color

    var body: some View {
        Canvas { context, size in Self.draw(in: context, center: CGPoint(x: size.width / 2, y: size.height / 2), radius: min(size.width, size.height) / 2, color: color) }
            .accessibilityHidden(true)
    }

    static func draw(in context: GraphicsContext, center: CGPoint, radius: CGFloat, color: Color) {
        var sun = context
        sun.clip(to: Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)))
        // Dolu bantların üst ve alt sınırları, yarıçap cinsinden.
        let bands: [(CGFloat, CGFloat)] = [(-1, 0.06), (0.1, 0.29), (0.35, 0.52), (0.6, 0.76), (0.86, 1)]
        for (top, bottom) in bands {
            sun.fill(Path(CGRect(x: center.x - radius, y: center.y + radius * top, width: radius * 2, height: radius * (bottom - top))), with: .color(color))
        }
    }
}

/// Afiş sahnesi: kemik rengi gökyüzü, kızıl güneş, gri dağlar, siyah toprak.
/// Güneşin yeri alttan ölçülür; böylece sahne yukarı uzasa da kahramanın arkasında kalır.
struct ShadowScene: View {
    var color: Color = .kehribar
    let sunHeight: CGFloat
    let sunRadius: CGFloat
    let ground: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.kemik
            TimelineView(.animation(minimumInterval: FrameRate.interval(20), paused: reduceMotion)) { timeline in
                Canvas { context, size in draw(in: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate) }
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height, base = h - ground
        SunDisc.draw(in: context, center: CGPoint(x: w / 2, y: h - sunHeight), radius: sunRadius, color: color)
        for i in 0..<4 { bird(in: context, size: size, index: i, time: time) }
        func ridge(_ points: [(CGFloat, CGFloat)], _ color: Color) {
            let path = Path { p in
                p.move(to: CGPoint(x: -5, y: h + 5))
                for (x, y) in points { p.addLine(to: CGPoint(x: x * w, y: base - y)) }
                p.addLine(to: CGPoint(x: w + 5, y: h + 5))
                p.closeSubpath()
            }
            context.fill(path, with: .color(color))
        }
        ridge([(-0.02, 34), (0.14, 88), (0.24, 52), (0.33, 74), (0.44, 8), (0.56, 0), (0.68, 60), (0.78, 44), (0.89, 104), (1.02, 62)], Color(hex: 0xA79F90))
        ridge([(-0.02, 10), (0.08, 44), (0.2, 6), (0.5, -10), (0.82, 4), (0.93, 50), (1.02, 20)], Color(hex: 0x7C7467))
        ridge([(-0.02, -12), (0.25, 4), (0.5, 12), (0.76, 2), (1.02, -10)], .cini)
        for i in 0..<16 { ash(in: context, size: size, index: i, time: time) }
    }

    private func bird(in context: GraphicsContext, size: CGSize, index: Int, time: Double) {
        let seed = Double(index), span = Double(size.width) + 80
        let x = (seed * 0.29 * span + time * (7 + seed * 2)).truncatingRemainder(dividingBy: span) - 40
        let y = Double(size.height - sunHeight - sunRadius * 0.8) + (seed * 0.61).truncatingRemainder(dividingBy: 1) * Double(sunRadius)
        let wing: Double = 5 + Foundation.sin(time * 5 + seed * 2) * 5
        let shape = Path { p in
            p.move(to: CGPoint(x: x - 13, y: y - wing))
            p.addLine(to: CGPoint(x: x, y: y + 3))
            p.addLine(to: CGPoint(x: x + 13, y: y - wing))
            p.addLine(to: CGPoint(x: x, y: y - 1))
            p.closeSubpath()
        }
        context.fill(shape, with: .color(.cini))
    }

    /// Rüzgârda uçuşan kül.
    private func ash(in context: GraphicsContext, size: CGSize, index: Int, time: Double) {
        let seed = Double(index)
        let x = Double(size.width) * (seed * 0.7549 + time * (0.02 + seed * 0.0012)).truncatingRemainder(dividingBy: 1)
        let y = Double(size.height) - Double(sunHeight + sunRadius) * (seed * 0.5698 + time * 0.013).truncatingRemainder(dividingBy: 1)
        let side = 2 + seed.truncatingRemainder(dividingBy: 3)
        context.fill(Path(CGRect(x: x, y: y, width: side, height: side)), with: .color(Color.cini.opacity(0.55)))
    }
}
