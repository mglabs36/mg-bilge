import SwiftUI

/// Ana ekranın bozkırı: gündüz güneş ve bulutlar, koyu temada ay ve yıldızlar; uzakta dağlar ve otağlar.
struct SteppeScene: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isNight: Bool { scheme == .dark }

    var body: some View {
        ZStack {
            LinearGradient(colors: isNight ? [Color(hex: 0x1B1B4B), Color(hex: 0x4A3A7E), Color(hex: 0xB0567A)] : [Color(hex: 0x1C8FB0), Color(hex: 0x6CC9C2), Color(hex: 0xFFE2A0)],
                           startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(minimumInterval: FrameRate.interval(20), paused: reduceMotion)) { timeline in
                Canvas { context, size in draw(in: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate) }
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        if isNight { stars(in: context, size: size, time: time) }
        let disc = CGRect(x: w * 0.72, y: h * 0.4, width: 74, height: 74)
        context.fill(Path(ellipseIn: disc.insetBy(dx: -22, dy: -22)), with: .color((isNight ? Color.white : Color(hex: 0xFFF1B0)).opacity(0.25)))
        context.fill(Path(ellipseIn: disc), with: .color(isNight ? Color(hex: 0xF7F0D8) : Color(hex: 0xFFD34D)))
        context.stroke(Path(ellipseIn: disc), with: .color(.cini), lineWidth: 3)
        for i in 0..<4 { cloud(in: context, size: size, index: i, time: time) }

        let mountain = isNight ? Color(hex: 0x3B3370) : Color(hex: 0x5AA79B)
        let snow = isNight ? Color(hex: 0xB9B4DC) : Color(hex: 0xF4FBF4)
        for (x, peak, half) in [(w * 0.12, h * 0.5, w * 0.3), (w * 0.5, h * 0.42, w * 0.36), (w * 0.9, h * 0.52, w * 0.32)] {
            let base = h * 0.84
            func edge(_ t: CGFloat, _ side: CGFloat) -> CGPoint { CGPoint(x: x + side * half * t, y: peak + (base - peak) * t) }
            let body = Path { p in p.move(to: edge(1, -1)); p.addLine(to: edge(0, 1)); p.addLine(to: edge(1, 1)); p.closeSubpath() }
            let cap = Path { p in
                p.move(to: edge(0.3, -1)); p.addLine(to: edge(0, 1)); p.addLine(to: edge(0.3, 1))
                p.addLine(to: CGPoint(x: x + half * 0.12, y: peak + (base - peak) * 0.22))
                p.addLine(to: CGPoint(x: x, y: peak + (base - peak) * 0.34))
                p.addLine(to: CGPoint(x: x - half * 0.13, y: peak + (base - peak) * 0.22))
                p.closeSubpath()
            }
            context.fill(body, with: .color(mountain))
            context.fill(cap, with: .color(snow))
            context.stroke(cap, with: .color(.cini), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
            context.stroke(body, with: .color(.cini), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        }
        hill(in: context, size: size, top: 0.76, bend: 0.68, color: isNight ? Color(hex: 0x3F5A4F) : Color(hex: 0x9CC45A))
        tent(in: context, at: CGPoint(x: w * 0.13, y: h * 0.77), scale: 0.8)
        tent(in: context, at: CGPoint(x: w * 0.87, y: h * 0.78), scale: 1)
        hill(in: context, size: size, top: 0.88, bend: 0.8, color: isNight ? Color(hex: 0x2C4238) : Color(hex: 0x74A63C))
    }

    private func stars(in context: GraphicsContext, size: CGSize, time: Double) {
        for i in 0..<34 {
            let seed = Double(i)
            let x = (seed * 0.7549).truncatingRemainder(dividingBy: 1) * Double(size.width)
            let y = (seed * 0.5698).truncatingRemainder(dividingBy: 1) * Double(size.height) * 0.55
            let glow: Double = 0.5 + 0.5 * Foundation.sin(time * 1.7 + seed * 2)
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 3, height: 3)), with: .color(.white.opacity(0.35 + glow * 0.6)))
        }
    }

    private func cloud(in context: GraphicsContext, size: CGSize, index: Int, time: Double) {
        let seed = Double(index)
        let span = Double(size.width) + 180
        let x = (seed * 0.31 * span + time * (5 + seed * 2)).truncatingRemainder(dividingBy: span) - 110
        let y = Double(size.height) * (0.2 + (seed * 0.37).truncatingRemainder(dividingBy: 0.28))
        let scale = CGFloat(0.7 + (seed * 0.53).truncatingRemainder(dividingBy: 0.5))
        var layer = context
        layer.translateBy(x: CGFloat(x), y: CGFloat(y))
        layer.scaleBy(x: scale, y: scale)
        let shape = Path { p in
            p.move(to: CGPoint(x: 10, y: 40))
            p.addCurve(to: CGPoint(x: 26, y: 14), control1: CGPoint(x: -8, y: 36), control2: CGPoint(x: 0, y: 10))
            p.addCurve(to: CGPoint(x: 66, y: 10), control1: CGPoint(x: 32, y: -8), control2: CGPoint(x: 58, y: -8))
            p.addCurve(to: CGPoint(x: 92, y: 40), control1: CGPoint(x: 94, y: 4), control2: CGPoint(x: 108, y: 34))
            p.closeSubpath()
        }
        layer.fill(shape, with: .color(isNight ? Color(hex: 0x7A6BB0) : .white))
        layer.stroke(shape, with: .color(.cini), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
    }

    private func hill(in context: GraphicsContext, size: CGSize, top: CGFloat, bend: CGFloat, color: Color) {
        let shape = Path { p in
            p.move(to: CGPoint(x: -10, y: size.height * top))
            p.addQuadCurve(to: CGPoint(x: size.width + 10, y: size.height * top), control: CGPoint(x: size.width / 2, y: size.height * bend))
            p.addLine(to: CGPoint(x: size.width + 10, y: size.height + 10))
            p.addLine(to: CGPoint(x: -10, y: size.height + 10))
            p.closeSubpath()
        }
        context.fill(shape, with: .color(color))
        context.stroke(shape, with: .color(.cini), lineWidth: 3)
    }

    private func tent(in context: GraphicsContext, at point: CGPoint, scale: CGFloat) {
        var layer = context
        layer.translateBy(x: point.x, y: point.y)
        layer.scaleBy(x: scale, y: scale)
        let line = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        let wall = Path(CGRect(x: -34, y: -26, width: 68, height: 32))
        let roof = Path { p in
            p.move(to: CGPoint(x: -42, y: -24))
            p.addQuadCurve(to: CGPoint(x: 42, y: -24), control: CGPoint(x: 0, y: -84))
            p.closeSubpath()
        }
        let door = Path(roundedRect: CGRect(x: -9, y: -18, width: 18, height: 24), cornerRadius: 4)
        layer.fill(wall, with: .color(Color(hex: 0xFFF3D6)))
        layer.stroke(wall, with: .color(.cini), style: line)
        layer.fill(Path(CGRect(x: -34, y: -24, width: 68, height: 7)), with: .color(Color(hex: 0xD8452F)))
        layer.fill(roof, with: .color(Color(hex: 0xF1DDB0)))
        layer.stroke(roof, with: .color(.cini), style: line)
        layer.fill(door, with: .color(Color(hex: 0x7A3E22)))
        layer.stroke(door, with: .color(.cini), style: line)
    }
}
