import SwiftUI

/// Oyunun simgesi olan bilgelik kitabı. Işığı nefes alır, altın karosu süzülür, harfler yükselir;
/// kazanınca parlayıp zıplar, kaybedince ışığı kısılır ve karo sayfaya iner.
struct MagicBookView: View {
    enum Mood { case calm, happy, sad }

    var mood: Mood = .calm
    let size: CGFloat
    /// Küçük ve çok yinelenen çizimler durağandır; pil harcamaz.
    var isStill = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(30), paused: reduceMotion || isStill)) { timeline in
            let pose = Pose(mood: mood, time: reduceMotion || isStill ? 0.6 : timeline.date.timeIntervalSinceReferenceDate)
            Canvas { context, canvas in
                var c = context
                c.scaleBy(x: canvas.width / 1024, y: canvas.height / 1024)
                BookArt(context: c, pose: pose).draw()
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Belirli bir andaki duruş.
private struct Pose {
    let time: Double
    /// 0 sönük, 1 en parlak.
    let light: Double
    let tileY: Double
    let tileTilt: Double
    let bookY: Double
    /// Sayfa kenarlarının kalkması.
    let flutter: Double
    let letters: Bool
    let rays: Bool

    init(mood: MagicBookView.Mood, time: Double) {
        self.time = time
        let wave: (Double, Double) -> Double = { speed, phase in Foundation.sin(time * speed + phase) }
        switch mood {
        case .calm:
            light = 0.72 + wave(1.6, 0) * 0.14
            tileY = wave(1.5, 0) * 20
            tileTilt = -7 + wave(0.9, 1) * 4
            bookY = 0
            flutter = max(0, wave(0.8, 0)) * 10
            letters = true
            rays = false
        case .happy:
            light = 1
            tileY = -abs(wave(4.2, 0)) * 62
            tileTilt = wave(4.2, 0) * 14
            bookY = -abs(wave(4.2, 0.35)) * 20
            flutter = abs(wave(8.4, 0)) * 30
            letters = true
            rays = true
        case .sad:
            light = 0.2 + wave(1.1, 0) * 0.06
            tileY = 118 + wave(1.1, 0) * 5
            tileTilt = 13
            bookY = 0
            flutter = 0
            letters = false
            rays = false
        }
    }
}

private struct BookArt {
    let context: GraphicsContext
    let pose: Pose

    private static let paper = [Color(hex: 0xF3E4C2), Color(hex: 0xFFFBEF), Color(hex: 0xFFE9A8)]
    private static let ink = Color(hex: 0xC9A868)
    private static let glow = Color(hex: 0xFFF6CF)

    func draw() {
        halo()
        if pose.rays { rays() }
        beam()
        var book = context
        book.translateBy(x: 0, y: CGFloat(pose.bookY))
        drawBook(in: book)
        if pose.letters { risingLetters() }
        tile()
        sparkles()
    }

    private func halo() {
        let rect = CGRect(x: 72, y: 0, width: 880, height: 880)
        let colors = [Self.glow.opacity(0.85 * pose.light), Color(hex: 0x8FF0D2).opacity(0.32 * pose.light), Color(hex: 0x8FF0D2).opacity(0)]
        context.fill(Path(ellipseIn: rect), with: .radialGradient(Gradient(colors: colors), center: CGPoint(x: 512, y: 430), startRadius: 0, endRadius: 440))
    }

    /// Kazanınca karonun arkasında dönen ışınlar.
    private func rays() {
        var layer = context
        layer.translateBy(x: 512, y: 380)
        layer.rotate(by: .degrees(pose.time * 24))
        for i in 0..<10 {
            var ray = layer
            ray.rotate(by: .degrees(Double(i) * 36))
            let shape = Path { p in
                p.move(to: .zero)
                p.addLine(to: CGPoint(x: -46, y: -500))
                p.addLine(to: CGPoint(x: 46, y: -500))
                p.closeSubpath()
            }
            ray.fill(shape, with: .linearGradient(Gradient(colors: [Self.glow.opacity(0.55), Self.glow.opacity(0)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: -480)))
        }
    }

    private func beam() {
        let shape = Path { p in
            p.move(to: CGPoint(x: 478, y: 780))
            p.addLine(to: CGPoint(x: 330, y: 60))
            p.addLine(to: CGPoint(x: 694, y: 60))
            p.addLine(to: CGPoint(x: 546, y: 780))
            p.closeSubpath()
        }
        context.fill(shape, with: .linearGradient(Gradient(colors: [Self.glow.opacity(0.7 * pose.light), Self.glow.opacity(0)]),
                                                  startPoint: CGPoint(x: 512, y: 760), endPoint: CGPoint(x: 512, y: 80)))
    }

    private func drawBook(in c: GraphicsContext) {
        let cover = Path { p in
            p.move(to: CGPoint(x: 512, y: 948))
            p.addCurve(to: CGPoint(x: 70, y: 896), control1: CGPoint(x: 410, y: 872), control2: CGPoint(x: 262, y: 860))
            p.addQuadCurve(to: CGPoint(x: 48, y: 876), control: CGPoint(x: 48, y: 898))
            p.addLine(to: CGPoint(x: 48, y: 676))
            p.addQuadCurve(to: CGPoint(x: 72, y: 652), control: CGPoint(x: 48, y: 652))
            p.addLine(to: CGPoint(x: 952, y: 652))
            p.addQuadCurve(to: CGPoint(x: 976, y: 676), control: CGPoint(x: 976, y: 652))
            p.addLine(to: CGPoint(x: 976, y: 876))
            p.addQuadCurve(to: CGPoint(x: 954, y: 896), control: CGPoint(x: 976, y: 898))
            p.addCurve(to: CGPoint(x: 512, y: 948), control1: CGPoint(x: 762, y: 860), control2: CGPoint(x: 614, y: 872))
        }
        c.fill(cover, with: .linearGradient(Gradient(colors: [Color(hex: 0xD9482E), Color(hex: 0x8E1F1C)]), startPoint: CGPoint(x: 512, y: 652), endPoint: CGPoint(x: 512, y: 948)))
        page(in: c)
        var right = c
        right.translateBy(x: 1024, y: 0)
        right.scaleBy(x: -1, y: 1)
        page(in: right)
        c.stroke(Path { p in p.move(to: CGPoint(x: 512, y: 672)); p.addLine(to: CGPoint(x: 512, y: 890)) }, with: .color(Color(hex: 0xB98A3E).opacity(0.6)), lineWidth: 10)
    }

    /// Sol sayfa; sağ sayfa bunun aynadaki görüntüsüdür.
    private func page(in c: GraphicsContext) {
        let lift = CGFloat(pose.flutter)
        func sheet(top: CGFloat, bottom: CGFloat) -> Path {
            Path { p in
                p.move(to: CGPoint(x: 512, y: bottom))
                p.addCurve(to: CGPoint(x: 92, y: bottom - 60 - lift), control1: CGPoint(x: 410, y: bottom - 76), control2: CGPoint(x: 272, y: bottom - 92 - lift / 2))
                p.addLine(to: CGPoint(x: 92, y: top - 62 - lift))
                p.addCurve(to: CGPoint(x: 512, y: top), control1: CGPoint(x: 272, y: top - 94 - lift / 2), control2: CGPoint(x: 410, y: top - 78))
                p.closeSubpath()
            }
        }
        c.fill(sheet(top: 694, bottom: 912), with: .color(Color(hex: 0xD8BE8A)))
        c.fill(sheet(top: 672, bottom: 890), with: .linearGradient(Gradient(colors: Self.paper), startPoint: CGPoint(x: 92, y: 600), endPoint: CGPoint(x: 512, y: 700)))
        for (i, end) in [CGFloat(416), 416, 340].enumerated() {
            let y = 668 + CGFloat(i) * 56 - lift
            let drop: CGFloat = i == 2 ? 12 : 34
            let line = Path { p in
                p.move(to: CGPoint(x: 152, y: y))
                p.addQuadCurve(to: CGPoint(x: end, y: y + drop + lift / 2), control: CGPoint(x: (152 + end) / 2 + 30, y: y - 16))
            }
            c.stroke(line, with: .color(Self.ink.opacity(0.75)), style: StrokeStyle(lineWidth: 17, lineCap: .round))
        }
    }

    /// Sayfadan kopup ışıkla yükselen küçük harfler.
    private func risingLetters() {
        for (i, letter) in ["S", "Ö", "Z", "Ğ", "İ", "Ç"].enumerated() {
            let seed = Double(i)
            let travel = (pose.time * 0.16 + seed / 6).truncatingRemainder(dividingBy: 1)
            let side: Double = i % 2 == 0 ? -1 : 1
            let sway: Double = Foundation.sin(pose.time * 1.3 + seed) * 18
            let x = 512 + side * (150 + travel * 180) + sway
            let y = 650 - travel * 560
            var layer = context
            layer.opacity = Foundation.sin(travel * Double.pi) * 0.9
            layer.translateBy(x: CGFloat(x), y: CGFloat(y))
            layer.rotate(by: .degrees(sway * 1.2))
            layer.draw(Text(letter).font(.system(size: 76, weight: .black, design: .rounded)).foregroundColor(Self.glow), at: .zero)
        }
    }

    private func tile() {
        var c = context
        c.translateBy(x: 512, y: 360 + CGFloat(pose.tileY))
        c.rotate(by: .degrees(pose.tileTilt))
        c.translateBy(x: -512, y: -360)
        c.fill(Path(roundedRect: CGRect(x: 322, y: 198, width: 380, height: 380), cornerRadius: 94, style: .continuous), with: .color(Color(hex: 0xC46E00)))
        c.fill(Path(roundedRect: CGRect(x: 322, y: 164, width: 380, height: 380), cornerRadius: 94, style: .continuous),
               with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE07A), Color(hex: 0xFFC22E), Color(hex: 0xFFA71A)]), startPoint: CGPoint(x: 512, y: 164), endPoint: CGPoint(x: 512, y: 544)))
        c.stroke(Path(roundedRect: CGRect(x: 336, y: 178, width: 352, height: 352), cornerRadius: 82, style: .continuous), with: .color(Self.glow.opacity(0.75)), lineWidth: 9)
        c.draw(Text("B").font(.system(size: 310, weight: .black, design: .rounded)).foregroundColor(Color(hex: 0x05494A)), at: CGPoint(x: 512, y: 356))
    }

    private func sparkles() {
        for (i, s) in [(196, 360, 60), (836, 262, 67), (806, 500, 40), (250, 170, 38)].enumerated() {
            let twinkle = 0.55 + 0.45 * Foundation.sin(pose.time * 2.4 + Double(i) * 1.7)
            let r = CGFloat(s.2) * CGFloat(0.6 + 0.4 * twinkle)
            let center = CGPoint(x: s.0, y: s.1)
            let star = Path { p in
                p.move(to: CGPoint(x: center.x, y: center.y - r))
                for (x, y) in [(r, CGFloat(0)), (0, r), (-r, 0), (0, -r)] {
                    p.addQuadCurve(to: CGPoint(x: center.x + x, y: center.y + y), control: center)
                }
            }
            context.fill(star, with: .color(Self.glow.opacity(twinkle * pose.light)))
        }
    }
}
