import BilgeCore
import SwiftUI

/// Katmanlardan canlandırılan siluet: nefes alır, gözleri yanıp söner, pelerini dalgalanır, silahını savurur.
struct HeroView: View {
    enum Mood: String { case calm = "sakin", happy = "sevinc", sad = "uzgun" }

    let hero: Hero
    let outfit: String
    var mood: Mood = .calm
    let size: CGFloat
    /// Küçük ve çok yinelenen çizimler durağandır; pil harcamaz.
    var isStill = false
    /// Her artışta bir darbe.
    var swings = 0
    /// Arkasındaki güneş; kendi güneşi olan sahnelerde kapatılır.
    var showsSun = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var swing: Double = 0
    @State private var lunge: CGFloat = 0

    private var height: CGFloat { size * 900 / 800 }

    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(30), paused: reduceMotion || isStill)) { timeline in
            figure(time: reduceMotion || isStill ? 0.8 : timeline.date.timeIntervalSinceReferenceDate)
        }
        .frame(width: size, height: height)
        .offset(x: lunge)
        .onChange(of: swings) { _ in strike() }
        .accessibilityHidden(true)
    }

    private func figure(time: Double) -> some View {
        let breath: Double = Foundation.sin(time * 1.6)
        let sway: Double = Foundation.sin(time * 1.1)
        // Zaferde silahını kaldırır, yenilgide başını eğer.
        let raise: Double = mood == .happy ? -10 : 0
        let blink = mood == .calm && time.truncatingRemainder(dividingBy: 4.6) < 0.14
        let face = blink ? "kirp" : mood.rawValue
        let headDrop: Double = mood == .sad ? 0.03 : breath * 0.004
        return ZStack {
            if showsSun { SunDisc(color: Outfit.color(outfit)).frame(width: size * 0.92, height: size * 0.92).offset(x: -size * 0.02, y: -height * 0.06) }
            layer("pelerin").rotationEffect(.degrees(sway * 2.2), anchor: UnitPoint(x: 0.5, y: 0.58))
            layer("kol").rotationEffect(.degrees(swing + raise + breath * 0.7), anchor: UnitPoint(x: 0.7, y: 0.58))
            layer("govde")
            if hero == .ata { shield(breath) }
            layer("bas-\(face)")
                .rotationEffect(.degrees(mood == .sad ? -5 : sway * 0.6), anchor: UnitPoint(x: 0.5, y: 0.6))
                .offset(y: height * CGFloat(headDrop))
            if hero == .hatun { shield(breath) }
        }
    }

    private func shield(_ breath: Double) -> some View { layer("kalkan").offset(y: height * CGFloat(breath) * 0.006) }
    private func layer(_ part: String) -> some View { Image("\(hero.rawValue)-\(outfit)-\(part)").resizable().frame(width: size, height: height) }

    private func strike() {
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.14)) { swing = -24 }
        withAnimation(.easeIn(duration: 0.13).delay(0.15)) { swing = 52; lunge = size * 0.26 }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.36)) { swing = 0; lunge = 0 }
    }
}

extension Outfit {
    /// Kuşamın vurgu rengi: göz, kuşak, kalkan ve güneş.
    static func color(_ id: String) -> Color {
        switch id {
        case "orman": return Color(hex: 0x4C8A3F)
        case "gece": return Color(hex: 0x3F74C4)
        case "ates": return Color(hex: 0xEE6A1A)
        case "buz": return Color(hex: 0x86D2EC)
        case "altin": return Color(hex: 0xE0A62C)
        default: return .kehribar
        }
    }
}

/// Oyuncunun seçtiği kahraman ve kuşam.
struct MascotView: View {
    var mood: HeroView.Mood = .calm
    let size: CGFloat
    var isStill = false
    var swings = 0
    var showsSun = true
    @EnvironmentObject private var app: AppModel

    var body: some View {
        HeroView(hero: app.progress.hero, outfit: app.progress.outfit, mood: mood, size: size, isStill: isStill, swings: swings, showsSun: showsSun)
    }
}

/// Düşman; vurulunca sarsılır, yenilince devrilir.
struct FoeView: View {
    let id: String
    let size: CGFloat
    var isHit = false
    var isDown = false
    /// Her artışta bir saldırı.
    var strikes = 0
    var isStill = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lunge: CGFloat = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(30), paused: reduceMotion || isStill)) { timeline in
            let time = reduceMotion || isStill ? 0 : timeline.date.timeIntervalSinceReferenceDate
            let bounce: Double = Foundation.sin(time * 1.5)
            let shiver: Double = isHit ? Foundation.sin(time * 60) * 7 : 0
            Image("d-\(id)-\(isHit || isDown ? "darbe" : "sakin")").resizable().frame(width: size, height: size)
                .scaleEffect(x: 1 - CGFloat(bounce) * 0.015, y: 1 + CGFloat(bounce) * 0.02, anchor: .bottom)
                .offset(x: CGFloat(shiver))
        }
        .rotationEffect(.degrees(isDown ? 84 : 0), anchor: .bottomTrailing)
        .opacity(isDown ? 0 : 1)
        .offset(x: lunge)
        .animation(.easeIn(duration: 0.5), value: isDown)
        .onChange(of: strikes) { _ in
            guard !reduceMotion else { return }
            withAnimation(.easeIn(duration: 0.16)) { lunge = -size * 0.3 }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.55).delay(0.17)) { lunge = 0 }
        }
        .accessibilityHidden(true)
    }
}
