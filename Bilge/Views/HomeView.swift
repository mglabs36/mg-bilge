import BilgeCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var active: GameMode?

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                hero
                LazyVGrid(columns: columns, spacing: 14) {
                    card(.hidden, status: hiddenStatus, order: 1) { HiddenMotif(game: app.dailyHidden) }
                    card(.quiz, status: "Anlamı bul", order: 2) { QuizMotif() }
                    card(.chain, status: "Son harften devam", order: 3) { ChainMotif() }
                    card(.match, status: "Eş ve zıt anlam", order: 4) { MatchMotif() }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .background(alignment: .top) {
            // Yukarı çekince de sahnenin rengi sürsün.
            VStack(spacing: 0) { GameMode.wheel.palette.top.frame(height: 300); Color.zemin }.ignoresSafeArea()
        }
        .fullScreenCover(item: $active) { mode in
            GameHost(mode: mode, app: app).preferredColorScheme(app.settings.theme.colorScheme)
        }
    }

    private var hiddenStatus: String {
        guard let game = app.dailyHidden, !game.guesses.isEmpty else { return "Günün kelimesi hazır" }
        return game.isOver ? "Bugünkü bitti, alıştır" : "\(HiddenGame.maxGuesses - game.guesses.count) denemen kaldı"
    }

    // MARK: Sahne

    private var hero: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                LevelRing(level: app.progress.level)
                VStack(alignment: .leading, spacing: 0) {
                    Text(app.progress.level.title).font(.karo(.headline)).foregroundColor(.white)
                    Text("\(app.progress.level.xpForNext - app.progress.level.xpInLevel) puan sonra seviye \(app.progress.level.number + 1)")
                        .font(.caption.weight(.semibold)).foregroundColor(.white.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                if app.streak > 0 {
                    Label("\(app.streak)", systemImage: "flame.fill")
                        .font(.karo(.subheadline)).foregroundColor(.white)
                        .padding(.horizontal, 11).padding(.vertical, 7)
                        .background(Color(hex: 0xC4412E), in: Capsule())
                        .accessibilityLabel("\(app.streak) günlük seri")
                }
                FeatherBadge(count: app.progress.feathers)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            TitleTiles().padding(.top, 22)
            OwlView(size: 200).padding(.top, 6).padding(.bottom, -22).zIndex(1)
            Button { active = .wheel } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Harf Çemberi").font(.karo(.title3))
                        Text("Bölüm \(app.progress.wheelLevel)").font(.subheadline.weight(.bold)).opacity(0.85)
                    }
                    Spacer()
                    Image(systemName: "play.fill").font(.title2.weight(.black))
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(DepthButtonStyle(corner: 22, minHeight: 68))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("mod-wheel")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 26)
        .background {
            Backdrop(palette: GameMode.wheel.palette)
                .clipShape(Layout.shape(36))
                .padding(.top, -200)
                .ignoresSafeArea(edges: .top)
        }
    }

    // MARK: Mod kartları

    private func card(_ mode: GameMode, status: String, order: Int, @ViewBuilder motif: () -> some View) -> some View {
        let shape = Layout.shape(26)
        return Button { active = mode } label: {
            VStack(alignment: .leading, spacing: 10) {
                motif().frame(maxWidth: .infinity, minHeight: 74, maxHeight: 74)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title).font(.karo(.headline)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
                    Text(status).font(.footnote.weight(.semibold)).foregroundColor(.white.opacity(0.9)).lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
            .background(mode.palette.gradient, in: shape)
            .background(shape.fill(mode.palette.depth).offset(y: 6))
            .padding(.bottom, 6)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(mode.title). \(status)")
        .accessibilityIdentifier("mod-\(mode.rawValue)")
        .entrance(order)
    }
}

/// B-İ-L-G-E karoları sırayla düşer, sonra hafifçe dalgalanır.
private struct TitleTiles: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(30), paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 7) {
                ForEach(Array("BİLGE".enumerated()), id: \.offset) { i, letter in
                    let wave: Double = reduceMotion ? 0 : Foundation.sin(time * 2 - Double(i) * 0.7)
                    LetterTile(text: String(letter), size: 52)
                        .offset(y: CGFloat(wave) * 4)
                        .rotationEffect(.degrees(wave * 2.5))
                        .entrance(i)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bilge")
        .accessibilityAddTraits(.isHeader)
    }
}

/// Simgedeki altın karo.
struct LetterTile: View {
    let text: String
    let size: CGFloat
    var face: Color = .kehribar
    var edge: Color = .kehribarAlt
    var ink: Color = .kehribarUstu

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.58, weight: .black, design: .rounded))
            .foregroundColor(ink)
            .frame(width: size, height: size)
            .background(face, in: Layout.shape(size * 0.26))
            .background(Layout.shape(size * 0.26).fill(edge).offset(y: size * 0.09))
    }
}

private struct HiddenMotif: View {
    let game: HiddenGame?

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<HiddenGame.length, id: \.self) { i in
                let last = game?.guesses.last
                MarkTile(text: last.map { Turkish.upper(Array($0)[i]) } ?? "?", mark: last.flatMap { word in game?.marks(for: word)[i] }, size: 27)
            }
        }
        .frame(maxHeight: .infinity)
    }
}

private struct QuizMotif: View {
    var body: some View {
        ZStack {
            Image(systemName: "book.fill").font(.system(size: 54, weight: .bold)).foregroundColor(.white.opacity(0.95))
            LetterTile(text: "?", size: 32).rotationEffect(.degrees(12)).offset(x: 36, y: -18)
        }
    }
}

private struct ChainMotif: View {
    var body: some View {
        HStack(spacing: -4) {
            LetterTile(text: "A", size: 40, face: .white, edge: Color(hex: 0xE3C9A8), ink: Color(hex: 0x6B2E06)).rotationEffect(.degrees(-8))
            Image(systemName: "link").font(.title3.weight(.black)).foregroundColor(.white).zIndex(1)
            LetterTile(text: "T", size: 40).rotationEffect(.degrees(8))
        }
    }
}

private struct MatchMotif: View {
    var body: some View {
        ZStack {
            LetterTile(text: "=", size: 42, face: .white, edge: Color(hex: 0xCDB9E6), ink: Color(hex: 0x40226F)).rotationEffect(.degrees(-10)).offset(x: -20, y: -4)
            LetterTile(text: "≠", size: 42).rotationEffect(.degrees(10)).offset(x: 22, y: 6)
        }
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
