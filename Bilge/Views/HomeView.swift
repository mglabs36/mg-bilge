import BilgeCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppModel
    @State private var active: GameMode?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                LevelBar(level: app.progress.level)
                wheelCard
                hiddenCard
                VStack(spacing: 0) {
                    ForEach([GameMode.quiz, .chain, .match]) { mode in
                        modeRow(mode)
                        if mode != .match { Divider().overlay(Color.cizgi).padding(.leading, 68) }
                    }
                }
                .background(Color.yuzey, in: RoundedRectangle(cornerRadius: Layout.corner, style: .continuous))
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.zemin.ignoresSafeArea())
        .fullScreenCover(item: $active) { mode in
            GameHost(mode: mode, app: app).preferredColorScheme(app.settings.theme.colorScheme)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            AppLogo(size: 44)
            Text("Bilge").font(.karo(.largeTitle)).foregroundColor(.murekkep).accessibilityAddTraits(.isHeader)
            Spacer()
            if app.streak > 0 {
                Label("\(app.streak)", systemImage: "flame.fill")
                    .font(.karo(.subheadline)).foregroundColor(.mercan)
                    .accessibilityLabel("\(app.streak) günlük seri")
            }
            FeatherBadge(count: app.progress.feathers)
        }
    }

    /// Ana mod: kapalı kobalt karo üzerinde çemberin kendisi.
    private var wheelCard: some View {
        Button { active = .wheel } label: {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(GameMode.wheel.title).font(.karo(.title2))
                    Text("Bölüm \(app.progress.wheelLevel)").font(.karo(.headline)).foregroundColor(.kehribar)
                    Text(GameMode.wheel.summary).font(.subheadline).opacity(0.9).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                WheelMotif().frame(width: 112, height: 112)
            }
            .foregroundColor(.white)
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Color(red: 0.11, green: 0.24, blue: 0.62), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("mod-wheel")
    }

    private var hiddenCard: some View {
        let daily = app.dailyHidden
        let status = daily?.isOver == true ? (daily?.isWon == true ? "Bugünün kelimesini çözdün. Alıştırma yap." : "Bugünkü bitti. Alıştırma yap.")
            : (daily?.guesses.isEmpty ?? true) ? "Bugünün kelimesi seni bekliyor" : "\(6 - (daily?.guesses.count ?? 0)) denemen kaldı"
        return Button { active = .hidden } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(0..<HiddenGame.length, id: \.self) { i in
                        let mark = daily.flatMap { game in game.guesses.last.map { game.marks(for: $0)[i] } }
                        MarkTile(text: daily?.guesses.last.map { Turkish.upper(Array($0)[i]) } ?? "", mark: mark, size: 40)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(.soluk)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(GameMode.hidden.title).font(.karo(.title3)).foregroundColor(.murekkep)
                    Text(status).font(.subheadline).foregroundColor(.soluk)
                }
            }
            .panel()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(GameMode.hidden.title). \(status)")
        .accessibilityIdentifier("mod-hidden")
    }

    private func modeRow(_ mode: GameMode) -> some View {
        Button { active = mode } label: {
            HStack(spacing: 14) {
                Image(systemName: mode.symbol).font(.title3.weight(.semibold)).foregroundColor(.turkuaz).frame(width: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title).font(.karo(.headline)).foregroundColor(.murekkep)
                    Text(mode.summary).font(.subheadline).foregroundColor(.soluk).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundColor(.soluk)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("mod-\(mode.rawValue)")
    }
}

extension GameMode {
    var symbol: String {
        switch self {
        case .wheel: return "circle.hexagongrid.fill"
        case .hidden: return "lock.fill"
        case .quiz: return "book.fill"
        case .chain: return "link"
        case .match: return "rectangle.2.swap"
        }
    }
}

/// B-İ-L-G-E harflerinden küçük çember.
private struct WheelMotif: View {
    var body: some View {
        ZStack {
            Circle().fill(.white.opacity(0.14))
            ForEach(Array("BİLGE".enumerated()), id: \.offset) { i, letter in
                let angle = Double(i) / 5 * 2 * .pi - .pi / 2
                Text(String(letter)).font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.08, green: 0.13, blue: 0.31))
                    .frame(width: 34, height: 34)
                    .background(.white, in: Circle())
                    .offset(x: cos(angle) * 36, y: sin(angle) * 36)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Seçilen modu kendi ViewModel'iyle açar.
struct GameHost: View {
    let mode: GameMode
    let app: AppModel

    var body: some View {
        switch mode {
        case .wheel: WheelView(app: app)
        case .hidden: HiddenView(app: app)
        case .quiz: QuizView(app: app)
        case .chain: ChainView(app: app)
        case .match: MatchView(app: app)
        }
    }
}
