import SwiftUI

/// Sürekli çizilen sahnelerin kare hızı. Arayüz testlerinde makineyi yormamak için düşürülür.
enum FrameRate {
    private static let isUITest = ProcessInfo.processInfo.arguments.contains("-uitest")
    static func interval(_ framesPerSecond: Double) -> Double { isUITest ? 0.5 : 1 / framesPerSecond }
}

/// Yanlış denemede sallanma.
struct Shake: GeometryEffect {
    var animatableData: CGFloat
    init(count: Int) { animatableData = CGFloat(count) }
    func effectValue(size: CGSize) -> ProjectionTransform {
        let wave: Double = Foundation.sin(Double(animatableData) * Double.pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: 9 * CGFloat(wave), y: 0))
    }
}

private struct ShakeModifier: ViewModifier {
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.modifier(Shake(count: reduceMotion ? 0 : count)).animation(.linear(duration: 0.35), value: count)
    }
}

/// Öğeler ekrana sırayla, aşağıdan yaylanarak gelir.
private struct EntranceModifier: ViewModifier {
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible || reduceMotion ? 0 : 36)
            .scaleEffect(isVisible || reduceMotion ? 1 : 0.92)
            .onAppear {
                guard !isVisible else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.72).delay(Double(order) * 0.07)) { isVisible = true }
            }
    }
}

extension View {
    /// "Hareketi Azalt" açıksa sallamaz.
    func shake(on count: Int) -> some View { modifier(ShakeModifier(count: count)) }
    func entrance(_ order: Int) -> some View { modifier(EntranceModifier(order: order)) }
}

/// Sıfırdan hedefe sayan puan.
struct CountingText: View, Animatable {
    var value: Double
    let prefix: String
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View { Text("\(prefix)\(Int(value.rounded()))").monospacedDigit() }
}

/// Sahne arka planı: renk geçişi, güneş ışınları, yükselen harfler ve ufukta mürekkep çizgili tepeler.
struct Backdrop: View {
    let palette: Palette
    var showsHills = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    private static let letters = Array("BİLGEÇÖŞĞÜKTRAMN").map(String.init)

    var body: some View {
        ZStack {
            palette.gradient
            RadialGradient(colors: [.white.opacity(0.2), .clear], center: UnitPoint(x: 0.5, y: 0.08), startRadius: 0, endRadius: 420)
            TimelineView(.animation(minimumInterval: FrameRate.interval(20), paused: reduceMotion)) { timeline in
                Canvas { context, size in
                    draw(in: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
            if scheme == .dark { Color.black.opacity(0.28) }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        rays(in: context, size: size, time: time)
        letters(in: context, size: size, time: time)
        if showsHills { hills(in: context, size: size) }
    }

    private func rays(in context: GraphicsContext, size: CGSize, time: Double) {
        var layer = context
        layer.translateBy(x: size.width / 2, y: size.height * 0.2)
        layer.rotate(by: .degrees(time * 2))
        let reach = max(size.width, size.height) * 1.2
        for i in 0..<12 {
            var ray = layer
            ray.rotate(by: .degrees(Double(i) * 30))
            let shape = Path { p in
                p.move(to: .zero)
                p.addLine(to: CGPoint(x: -reach * 0.13, y: -reach))
                p.addLine(to: CGPoint(x: reach * 0.13, y: -reach))
                p.closeSubpath()
            }
            ray.fill(shape, with: .color(.white.opacity(0.055)))
        }
    }

    private func hills(in context: GraphicsContext, size: CGSize) {
        let w = size.width, h = size.height
        let far = Path { p in
            p.move(to: CGPoint(x: -10, y: h * 0.9))
            p.addQuadCurve(to: CGPoint(x: w * 0.45, y: h * 0.9), control: CGPoint(x: w * 0.2, y: h * 0.8))
            p.addQuadCurve(to: CGPoint(x: w + 10, y: h * 0.88), control: CGPoint(x: w * 0.75, y: h * 0.82))
            p.addLine(to: CGPoint(x: w + 10, y: h + 10))
            p.addLine(to: CGPoint(x: -10, y: h + 10))
            p.closeSubpath()
        }
        let near = Path { p in
            p.move(to: CGPoint(x: -10, y: h * 0.95))
            p.addQuadCurve(to: CGPoint(x: w + 10, y: h * 0.96), control: CGPoint(x: w * 0.55, y: h * 0.88))
            p.addLine(to: CGPoint(x: w + 10, y: h + 10))
            p.addLine(to: CGPoint(x: -10, y: h + 10))
            p.closeSubpath()
        }
        for (path, shade) in [(far, 0.35), (near, 0.75)] {
            context.fill(path, with: .color(palette.depth.opacity(shade)))
            context.stroke(path, with: .color(Color.cini.opacity(0.55)), lineWidth: 3)
        }
    }

    private func letters(in context: GraphicsContext, size: CGSize, time: Double) {
        for (i, letter) in Self.letters.enumerated() {
            let seed = Double(i)
            let speed = 0.008 + (seed * 0.37).truncatingRemainder(dividingBy: 1) * 0.012
            let travel = (seed * 0.618 + time * speed).truncatingRemainder(dividingBy: 1)
            let sway: Double = Foundation.sin(time * 0.4 + seed) * 12
            let x = (seed * 0.7549 + 0.1).truncatingRemainder(dividingBy: 1) * Double(size.width) + sway
            let y = (1.1 - travel * 1.2) * Double(size.height)
            var layer = context
            layer.opacity = 0.09
            layer.translateBy(x: CGFloat(x), y: CGFloat(y))
            layer.rotate(by: .degrees(Foundation.sin(time * 0.25 + seed * 2) * 22))
            let fontSize = CGFloat(34 + (i * 17) % 44)
            layer.draw(Text(letter).font(.system(size: fontSize, weight: .black, design: .rounded)).foregroundColor(.white), at: .zero)
        }
    }
}

/// Kazanınca yağan harf ve kağıt parçaları; üç buçuk saniyede biter.
struct Confetti: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private static let duration = 3.6
    private static let colors: [Color] = [.kehribar, .white, Color(hex: 0x3AD6B7), Color(hex: 0xFF8F73), Color(hex: 0x8AB4FF)]
    private static let letters = Array("ABCÇDEĞIİLÖŞÜ").map(String.init)

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation(minimumInterval: FrameRate.interval(40))) { timeline in
                let time = timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    if time < Self.duration { draw(in: context, size: size, time: time) }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        for i in 0..<70 {
            let seed = Double(i)
            let r1 = (seed * 0.754877).truncatingRemainder(dividingBy: 1), r2 = (seed * 0.569840).truncatingRemainder(dividingBy: 1)
            // Ortadan yukarı fırlar, sonra yerçekimiyle süzülür.
            let vx = (r1 - 0.5) * Double(size.width) * 0.9
            let vy = -(320 + r2 * 420)
            let x = Double(size.width) / 2 + vx * time
            let y = Double(size.height) * 0.42 + vy * time + 260 * time * time
            guard y < Double(size.height) + 40 else { continue }
            var layer = context
            layer.opacity = min(1, (Self.duration - time) * 1.4)
            layer.translateBy(x: CGFloat(x), y: CGFloat(y))
            layer.rotate(by: .degrees(time * (120 + r2 * 260) * (i % 2 == 0 ? 1 : -1)))
            let color = Self.colors[i % Self.colors.count]
            if i % 4 == 0 {
                layer.draw(Text(Self.letters[i % Self.letters.count]).font(.system(size: 22, weight: .black, design: .rounded)).foregroundColor(color), at: .zero)
            } else {
                let flip: Double = abs(Foundation.cos(time * 5 + seed))
                let rect = CGRect(x: -5, y: -7 * CGFloat(flip), width: 10, height: max(2, 14 * CGFloat(flip)))
                layer.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
            }
        }
    }
}
