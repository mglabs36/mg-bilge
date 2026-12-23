import BilgeCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var active: Launch?
    @State private var shownRelease: AppRelease?

    /// Açılacak oyun ve varsa konusu.
    private struct Launch: Identifiable {
        let mode: GameMode
        var topicID: String?
        var id: String { mode.rawValue + (topicID ?? "") }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                hero
                if let release = app.newRelease { releaseBanner(release).padding(.horizontal, 16) }
                LazyVGrid(columns: columns, spacing: 14) {
                    card(.hidden, status: hiddenStatus, order: 1) { HiddenMotif(game: app.dailyHidden) }
                    card(.quiz, status: "Anlamı bul", order: 2) { QuizMotif() }
                    card(.chain, status: "Son harften devam", order: 3) { ChainMotif() }
                    card(.match, status: "Eş ve zıt anlam", order: 4) { MatchMotif() }
                }
                .padding(.horizontal, 16)
                if !app.installed.isEmpty { topics }
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .background(alignment: .top) {
            // Yukarı çekince de sahnenin rengi sürsün.
            VStack(spacing: 0) { GameMode.wheel.palette.top.frame(height: 300); Color.zemin }.ignoresSafeArea()
        }
        .sheet(item: $shownRelease) { AppUpdateSheet(release: $0) }
        .fullScreenCover(item: $active) { launch in
            GameHost(mode: launch.mode, topicID: launch.topicID, app: app).preferredColorScheme(app.settings.theme.colorScheme)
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

            TitleTiles().padding(.top, 16)
            MagicBookView(size: 168).padding(.top, 2).padding(.bottom, -6).zIndex(1)
            Button { active = Launch(mode: .wheel) } label: {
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
        .padding(.bottom, 20)
        .background {
            Backdrop(palette: GameMode.wheel.palette)
                .clipShape(Layout.shape(36))
                .padding(.top, -200)
                .ignoresSafeArea(edges: .top)
        }
    }

    private func releaseBanner(_ release: AppRelease) -> some View {
        Button { shownRelease = release } label: {
            HStack(spacing: 14) {
                Image(systemName: "arrow.down.app.fill").font(.title.weight(.bold))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Yeni sürüm hazır").font(.karo(.headline))
                    Text("\(release.version) sürümünde neler var, bak").font(.footnote.weight(.semibold)).opacity(0.85)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.headline.weight(.heavy))
            }
        }
        .buttonStyle(DepthButtonStyle(corner: 20, minHeight: 60, alignment: .leading))
        .accessibilityIdentifier("yeni-surum")
    }

    /// İndirilen paketler; dokununca Bilgi Turu o konuyla açılır.
    private var topics: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Konular").font(.karo(.title3)).foregroundColor(.murekkep).padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(app.installed) { pack in
                        Button { active = Launch(mode: .quiz, topicID: pack.id) } label: {
                            VStack(spacing: 8) {
                                Image(systemName: pack.symbol).font(.title2.weight(.heavy)).foregroundColor(.white)
                                    .frame(width: 58, height: 58).background(Palette.forID(pack.id).gradient, in: Layout.shape(18))
                                Text(pack.title).font(.caption.weight(.bold)).foregroundColor(.murekkep).multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                            }
                            .frame(width: 92)
                            .padding(.vertical, 12)
                            .background(Color.yuzey, in: Layout.shape(22))
                        }
                        .buttonStyle(CardButtonStyle())
                        .accessibilityLabel("\(pack.title), Bilgi Turu")
                        .accessibilityIdentifier("ana-konu-\(pack.id)")
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: Mod kartları

    private func card(_ mode: GameMode, status: String, order: Int, @ViewBuilder motif: () -> some View) -> some View {
        let shape = Layout.shape(26)
        return Button { active = Launch(mode: mode) } label: {
            VStack(alignment: .leading, spacing: 10) {
                motif().frame(maxWidth: .infinity, minHeight: 60, maxHeight: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title).font(.karo(.headline)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
                    Text(status).font(.footnote.weight(.semibold)).foregroundColor(.white.opacity(0.9)).lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 134, alignment: .topLeading)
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
    let topicID: String?
    let app: AppModel

    var body: some View {
        switch mode {
        case .wheel: WheelView(app: app)
        case .hidden: HiddenView(app: app)
        case .quiz: QuizView(app: app, topicID: topicID)
        case .chain: ChainView(app: app)
        case .match: MatchView(app: app)
        }
    }
}
