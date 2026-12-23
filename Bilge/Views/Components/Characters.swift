import BilgeCore
import SwiftUI

/// Katmanlardan canlandırılan kahraman: nefes alır, göz kırpar, pelerini dalgalanır, kılıç sallar.
struct HeroView: View {
    enum Mood: String { case calm = "sakin", happy = "sevinc", sad = "uzgun" }

    let hero: Hero
    let outfit: String
    var mood: Mood = .calm
    let size: CGFloat
    /// Küçük ve çok yinelenen çizimler durağandır; pil harcamaz.
    var isStill = false
    /// Her artışta bir kılıç darbesi.
    var swings = 0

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
        let breath: Double = Foundation.sin(time * 2.1)
        let sway: Double = Foundation.sin(time * 1.5)
        let hop: Double = mood == .happy ? -abs(Foundation.sin(time * 5)) * 0.07 : 0
        let cheer: Double = mood == .happy ? Foundation.sin(time * 10) * 12 - 8 : 0
        let blink = mood == .calm && time.truncatingRemainder(dividingBy: 3.4) < 0.16
        let face = blink ? "kirp" : mood.rawValue
        let headDrop: Double = mood == .sad ? 0.025 : breath * 0.006
        return ZStack {
            layer("pelerin").rotationEffect(.degrees(sway * 2.2), anchor: UnitPoint(x: 0.5, y: 0.58))
            layer("kol").rotationEffect(.degrees(swing + cheer + breath * 1.6), anchor: UnitPoint(x: 0.66, y: 0.68))
            layer("govde")
            if hero == .ata { shield(breath) }
            layer("bas-\(face)")
                .rotationEffect(.degrees(mood == .sad ? 5 : sway * 1.2), anchor: UnitPoint(x: 0.5, y: 0.6))
                .offset(y: height * CGFloat(headDrop))
            if hero == .hatun { shield(breath) }
        }
        .offset(y: height * CGFloat(hop))
    }

    private func shield(_ breath: Double) -> some View { layer("kalkan").offset(y: height * CGFloat(breath) * 0.006) }
    private func layer(_ part: String) -> some View { Image("\(hero.rawValue)-\(outfit)-\(part)").resizable().frame(width: size, height: height) }

    private func strike() {
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.14)) { swing = -46 }
        withAnimation(.easeIn(duration: 0.13).delay(0.15)) { swing = 74; lunge = size * 0.22 }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.36)) { swing = 0; lunge = 0 }
    }
}

/// Oyuncunun seçtiği kahraman ve kuşam.
struct MascotView: View {
    var mood: HeroView.Mood = .calm
    let size: CGFloat
    var isStill = false
    var swings = 0
    @EnvironmentObject private var app: AppModel

    var body: some View {
        HeroView(hero: app.progress.hero, outfit: app.progress.outfit, mood: mood, size: size, isStill: isStill, swings: swings)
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
            let bounce: Double = Foundation.sin(time * 2.6)
            let shiver: Double = isHit ? Foundation.sin(time * 60) * 7 : 0
            Image("d-\(id)-\(isHit || isDown ? "darbe" : "sakin")").resizable().frame(width: size, height: size)
                .scaleEffect(x: 1 - CGFloat(bounce) * 0.015, y: 1 + CGFloat(bounce) * 0.02, anchor: .bottom)
                .offset(x: CGFloat(shiver))
        }
        .brightness(isHit ? 0.25 : 0)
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
