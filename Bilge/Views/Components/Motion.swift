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

/// Oyunların arkasındaki gece: sönük güneş, kara tepeler ve yükselen korlar.
struct Backdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x1C1817), Color(hex: 0x0B0A0A)], startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(minimumInterval: FrameRate.interval(20), paused: reduceMotion)) { timeline in
                Canvas { context, size in draw(in: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate) }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        SunDisc.draw(in: context, center: CGPoint(x: w / 2, y: h * 0.4), radius: min(w * 0.62, 420), color: Color(hex: 0x3A0E10))
        for (points, color) in [([(-0.02, 0.8), (0.16, 0.7), (0.3, 0.79), (0.5, 0.75), (0.7, 0.82), (0.88, 0.69), (1.02, 0.77)], Color(hex: 0x191514)),
                                ([(-0.02, 0.88), (0.22, 0.84), (0.46, 0.9), (0.66, 0.83), (1.02, 0.89)], Color(hex: 0x0B0A0A))] as [([(CGFloat, CGFloat)], Color)] {
            let ridge = Path { p in
                p.move(to: CGPoint(x: -5, y: h + 5))
                for (x, y) in points { p.addLine(to: CGPoint(x: x * w, y: y * h)) }
                p.addLine(to: CGPoint(x: w + 5, y: h + 5))
                p.closeSubpath()
            }
            context.fill(ridge, with: .color(color))
        }
        for i in 0..<22 {
            let seed = Double(i)
            let travel = (seed * 0.618 + time * (0.012 + (seed * 0.37).truncatingRemainder(dividingBy: 1) * 0.02)).truncatingRemainder(dividingBy: 1)
            let drift: Double = Foundation.sin(time * 0.6 + seed) * 10
            let x = (seed * 0.7549 + 0.1).truncatingRemainder(dividingBy: 1) * Double(w) + drift
            let side = 2 + seed.truncatingRemainder(dividingBy: 3)
            context.fill(Path(CGRect(x: x, y: (1 - travel) * Double(h), width: side, height: side)), with: .color(Color(hex: 0xE8383E).opacity(0.7 * (1 - travel))))
        }
    }
}

/// Kazanınca yağan harf ve kağıt parçaları; üç buçuk saniyede biter.
struct Confetti: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private static let duration = 3.6
    private static let colors: [Color] = [.kehribar, .white, Color(hex: 0xD9D2C3), Color(hex: 0xE8383E), Color(hex: 0x8E8678)]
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
                layer.draw(Text(Self.letters[i % Self.letters.count]).font(.karo(size: 22)).foregroundColor(color), at: .zero)
            } else {
                let flip: Double = abs(Foundation.cos(time * 5 + seed))
                let rect = CGRect(x: -5, y: -7 * CGFloat(flip), width: 10, height: max(2, 14 * CGFloat(flip)))
                layer.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
            }
        }
    }
}
