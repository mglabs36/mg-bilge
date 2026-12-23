import SwiftUI

/// Oyunun maskotu Bilge. Simgeyle aynı çizim; nefes alır, göz kırpar, etrafına bakar ve sonuca göre sevinir ya da üzülür.
struct OwlView: View {
    enum Mood { case calm, happy, sad }

    var mood: Mood = .calm
    let size: CGFloat
    /// Küçük ve çok yinelenen baykuşlar durağan çizilir; pil harcamaz.
    var isStill = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(30), paused: reduceMotion || isStill)) { timeline in
            let pose = Pose(mood: mood, time: reduceMotion || isStill ? 0.5 : timeline.date.timeIntervalSinceReferenceDate)
            Canvas { context, canvas in
                var c = context
                c.scaleBy(x: canvas.width / 1024, y: canvas.height / 1060)
                OwlArt(context: c, pose: pose).draw()
            }
            .offset(y: CGFloat(pose.lift) * size / 1024)
            .rotationEffect(.degrees(pose.tilt), anchor: .bottom)
        }
        .frame(width: size, height: size * 1060 / 1024)
        .accessibilityHidden(true)
    }
}

/// Belirli bir andaki duruş.
private struct Pose {
    let mood: OwlView.Mood
    /// 0 açık, 1 kapalı göz kapağı.
    let blink: Double
    let gazeX: Double
    let gazeY: Double
    let wing: Double
    let lift: Double
    let tilt: Double

    init(mood: OwlView.Mood, time: Double) {
        self.mood = mood
        let wave: (Double, Double) -> Double = { speed, phase in Foundation.sin(time * speed + phase) }
        let inBlink = time.truncatingRemainder(dividingBy: 3.7)
        let quick = inBlink < 0.22 ? 1 - abs(inBlink - 0.11) / 0.11 : 0
        switch mood {
        case .calm:
            blink = quick
            // Bakış birkaç saniyede bir yön değiştirir.
            gazeX = max(-1, min(1, wave(0.7, 0) * 2.2)) * 18
            gazeY = max(-1, min(1, wave(0.43, 1) * 1.6)) * 8
            wing = 0
            lift = wave(1.8, 0) * 8
            tilt = wave(0.9, 0.6) * 1.5
        case .happy:
            blink = 0
            gazeX = 0
            gazeY = 0
            wing = abs(wave(9, 0))
            lift = -abs(wave(4.5, 0)) * 70
            tilt = wave(4.5, 0) * 4
        case .sad:
            blink = max(0.42, quick)
            gazeX = 0
            gazeY = 22
            wing = 0
            lift = wave(1.2, 0) * 5 + 10
            tilt = -3
        }
    }
}

private struct OwlArt {
    let context: GraphicsContext
    let pose: Pose

    private static let cream = [Color(hex: 0xFFFDF6), Color(hex: 0xF6E9CD), Color(hex: 0xDDBF8D)]
    private static let feather = [Color(hex: 0xE9CF9F), Color(hex: 0xB98A4E)]
    private static let brown = Color(hex: 0x7A4A14)

    func draw() {
        feet()
        body()
        eye(center: CGPoint(x: 336, y: 426), disk: CGPoint(x: 322, y: 420), mirrored: false)
        eye(center: CGPoint(x: 688, y: 426), disk: CGPoint(x: 702, y: 420), mirrored: true)
        beak()
        tile()
    }

    private func vertical(_ colors: [Color], _ top: CGFloat, _ bottom: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: 512, y: top), endPoint: CGPoint(x: 512, y: bottom))
    }

    private func curve(_ start: (CGFloat, CGFloat), _ segments: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)], closed: Bool = true) -> Path {
        Path { p in
            p.move(to: CGPoint(x: start.0, y: start.1))
            for s in segments {
                p.addCurve(to: CGPoint(x: s.4, y: s.5), control1: CGPoint(x: s.0, y: s.1), control2: CGPoint(x: s.2, y: s.3))
            }
            if closed { p.closeSubpath() }
        }
    }

    private func mirror(_ path: Path) -> Path { path.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 1024, ty: 0)) }

    private func feet() {
        for x in [CGFloat(360), 664] {
            for dx in [CGFloat(-44), 0, 44] {
                context.fill(Path(ellipseIn: CGRect(x: x + dx - 26, y: 990, width: 52, height: 62)), with: .color(Color(hex: 0xF07A3A)))
            }
        }
    }

    private func body() {
        let outline = curve((126, 84), [(178, 172, 262, 190, 392, 196), (470, 180, 554, 180, 632, 196), (762, 190, 846, 172, 898, 84),
                                        (930, 200, 890, 300, 908, 400), (944, 560, 950, 760, 850, 900), (770, 1010, 640, 1026, 512, 1026),
                                        (384, 1026, 254, 1010, 174, 900), (74, 760, 80, 560, 116, 400), (134, 300, 94, 200, 126, 84)])
        context.fill(outline, with: vertical(Self.cream, 84, 1026))
        let ear = curve((126, 84), [(178, 172, 262, 190, 392, 196), (290, 212, 190, 262, 116, 400), (134, 300, 94, 200, 126, 84)])
        context.fill(ear, with: vertical(Self.feather, 84, 400))
        context.fill(mirror(ear), with: vertical(Self.feather, 84, 400))
        for y in [CGFloat(700), 790, 880] {
            for x in [CGFloat(290), 678] {
                let p = Path { p in
                    p.move(to: CGPoint(x: x, y: y))
                    p.addQuadCurve(to: CGPoint(x: x + 56, y: y), control: CGPoint(x: x + 28, y: y + 34))
                }
                context.stroke(p, with: .color(Color(hex: 0xC49A5C).opacity(0.7)), style: StrokeStyle(lineWidth: 16, lineCap: .round))
            }
        }
        let crest = curve((512, 196), [(474, 230, 456, 272, 460, 326), (478, 350, 495, 373, 512, 396), (529, 373, 546, 350, 564, 326), (568, 272, 550, 230, 512, 196)])
        context.fill(crest, with: .color(Color(hex: 0xD9B77F)))
        wing(mirrored: false)
        wing(mirrored: true)
    }

    private func wing(mirrored: Bool) {
        let shape = curve((112, 430), [(40, 600, 52, 800, 176, 902), (268, 860, 222, 640, 112, 430)])
        var layer = context
        if mirrored {
            layer.translateBy(x: 1024, y: 0)
            layer.scaleBy(x: -1, y: 1)
        }
        layer.translateBy(x: 120, y: 450)
        layer.rotate(by: .degrees(pose.wing * 42))
        layer.translateBy(x: -120, y: -450)
        layer.fill(shape, with: vertical(Self.feather, 430, 902))
    }

    private func eye(center: CGPoint, disk: CGPoint, mirrored: Bool) {
        func circle(_ c: CGPoint, _ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)) }
        context.fill(circle(CGPoint(x: disk.x, y: disk.y + 10), 208), with: .color(Color(hex: 0x8A5F2B).opacity(0.22)))
        context.fill(circle(disk, 204), with: .radialGradient(Gradient(colors: [.white, Color(hex: 0xFFF8E8), Color(hex: 0xEBD2A3)]),
                                                              center: CGPoint(x: disk.x, y: disk.y - 40), startRadius: 0, endRadius: 250))
        if pose.mood == .happy {
            // Gülen göz
            let smile = Path { p in
                p.move(to: CGPoint(x: center.x - 96, y: center.y + 40))
                p.addQuadCurve(to: CGPoint(x: center.x + 96, y: center.y + 40), control: CGPoint(x: center.x, y: center.y - 118))
            }
            context.stroke(smile, with: .color(Color(hex: 0x3A2208)), style: StrokeStyle(lineWidth: 38, lineCap: .round))
            return
        }
        context.fill(circle(center, 138), with: .color(Color(hex: 0x5A2E00)))
        context.fill(circle(center, 126), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE36B), Color(hex: 0xFFB01F), Color(hex: 0xE06A00)]),
                                                                center: CGPoint(x: center.x, y: center.y + 55), startRadius: 0, endRadius: 180))
        let pupil = CGPoint(x: center.x + CGFloat(pose.gazeX), y: center.y + CGFloat(pose.gazeY))
        context.fill(circle(pupil, 80), with: .color(Color(hex: 0x1B0F0A)))
        context.fill(circle(CGPoint(x: pupil.x + 38, y: pupil.y - 34), 31), with: .color(.white))
        context.fill(circle(CGPoint(x: pupil.x - 26, y: pupil.y + 38), 14), with: .color(.white.opacity(0.75)))
        lid(center: center, circle: circle(center, 141))
    }

    /// Göz kapağı irisin üstünden aşağı iner; dinlenirken yalnızca ucu görünür.
    private func lid(center: CGPoint, circle: Path) {
        let bottom = center.y - 96 + CGFloat(pose.blink) * 226
        var layer = context
        layer.clip(to: circle)
        let cover = Path { p in
            p.move(to: CGPoint(x: center.x - 160, y: center.y - 180))
            p.addLine(to: CGPoint(x: center.x + 160, y: center.y - 180))
            p.addLine(to: CGPoint(x: center.x + 160, y: bottom + 40))
            p.addQuadCurve(to: CGPoint(x: center.x - 160, y: bottom + 40), control: CGPoint(x: center.x, y: bottom - 24))
            p.closeSubpath()
        }
        layer.fill(cover, with: .color(Color(hex: 0xE8CB97)))
        let edge = Path { p in
            p.move(to: CGPoint(x: center.x - 160, y: bottom + 40))
            p.addQuadCurve(to: CGPoint(x: center.x + 160, y: bottom + 40), control: CGPoint(x: center.x, y: bottom - 24))
        }
        layer.stroke(edge, with: .color(Self.brown), style: StrokeStyle(lineWidth: 15))
    }

    private func beak() {
        let shape = curve((512, 486), [(552, 496, 574, 522, 572, 552), (566, 596, 536, 628, 512, 650), (488, 628, 458, 596, 452, 552), (450, 522, 472, 496, 512, 486)])
        context.fill(shape, with: vertical([Color(hex: 0xFF9A5C), Color(hex: 0xE2492A)], 486, 650))
    }

    private func tile() {
        let edge = Path(roundedRect: CGRect(x: 382, y: 708, width: 260, height: 260), cornerRadius: 60, style: .continuous)
        let face = Path(roundedRect: CGRect(x: 382, y: 686, width: 260, height: 260), cornerRadius: 60, style: .continuous)
        context.fill(edge, with: .color(Color(hex: 0xC46E00)))
        context.fill(face, with: vertical([Color(hex: 0xFFD65C), Color(hex: 0xFFAE1A)], 686, 946))
        context.draw(Text("B").font(.system(size: 210, weight: .black, design: .rounded)).foregroundColor(Color(hex: 0x05494A)), at: CGPoint(x: 512, y: 816))
    }
}
