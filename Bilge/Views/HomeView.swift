import BilgeCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var active: Launch?
    @State private var shownRelease: AppRelease?
    @State private var showsWardrobe = false
    @State private var showsNotebook = false
    @State private var swings = 0
    @State private var line: String?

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
                notebookCard.padding(.horizontal, 16)
                LazyVGrid(columns: columns, spacing: 14) {
                    card(.wheel, status: app.wheelGame.map { "Bölüm \($0.puzzle.level), yarım kaldı" } ?? "Bölüm \(app.progress.wheelLevel)", order: 1) { WheelMotif() }
                    card(.search, status: "Tabloda gizlenenleri bul", order: 2) { SearchMotif() }
                    card(.hidden, status: hiddenStatus, order: 1) { HiddenMotif(game: app.dailyHidden) }
                    card(.lightning, status: "60 saniye, doğru mu?", order: 2) { LightningMotif() }
                    card(.quiz, status: "Anlamı bul", order: 2) { QuizMotif() }
                    card(.chain, status: "Son harften devam", order: 3) { ChainMotif() }
                }
                .padding(.horizontal, 16)
                // Tek kalan kart iki sütunu birden kaplar.
                card(.match, status: "Eş ve zıt anlam", order: 4) { MatchMotif() }.padding(.horizontal, 16)
                if !app.installed.isEmpty { topics }
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .background(Color.zemin.ignoresSafeArea())
        .sheet(item: $shownRelease) { AppUpdateSheet(release: $0) }
        .sheet(isPresented: $showsWardrobe) { WardrobeView().preferredColorScheme(app.settings.theme.colorScheme) }
        .sheet(isPresented: $showsNotebook) { NotebookView().preferredColorScheme(app.settings.theme.colorScheme) }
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
                HStack(spacing: 10) {
                    LevelRing(level: app.progress.level, size: 42)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(app.progress.level.title).font(.karo(.subheadline)).foregroundColor(.white).lineLimit(1)
                        Text("\(app.progress.level.xpForNext - app.progress.level.xpInLevel) puan kaldı")
                            .font(.caption.weight(.semibold)).foregroundColor(.white.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .padding(.leading, 6).padding(.trailing, 14).padding(.vertical, 5)
                .background(Color.cini.opacity(0.75), in: Capsule())
                Spacer(minLength: 0)
                if app.streak > 0 {
                    Label("\(app.streak)", systemImage: "flame.fill")
                        .font(.karo(.subheadline)).foregroundColor(.white)
                        .padding(.horizontal, 11).padding(.vertical, 7)
                        .background(Color(hex: 0xC4412E), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.cini, lineWidth: 2))
                        .accessibilityLabel("\(app.streak) günlük seri")
                }
                FeatherBadge(count: app.progress.feathers)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            TitleTiles().padding(.top, 14)
            SpeechBubble(text: speech).padding(.top, 14)
            Button(action: talk) { MascotView(size: 214, swings: swings) }
                .buttonStyle(CardButtonStyle())
                .accessibilityLabel("\(app.progress.hero.title), dokununca konuşur")
                .accessibilityIdentifier("kahraman")
                .frame(maxWidth: .infinity)
                .overlay(alignment: .bottomTrailing) {
                    Button { showsWardrobe = true } label: {
                        Image(systemName: "tshirt.fill").font(.system(size: 20, weight: .black)).foregroundColor(.kehribarUstu)
                            .frame(width: 50, height: 50).background(Color.kehribar, in: Circle())
                            .overlay(Circle().strokeBorder(Color.cini, lineWidth: 2.5))
                    }
                    .buttonStyle(CardButtonStyle())
                    .padding(.bottom, 14)
                    .accessibilityLabel("Kuşam")
                    .accessibilityIdentifier("kusam")
                }
                .padding(.bottom, -8).zIndex(1)
            Button { active = Launch(mode: .battle) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Söz Savaşı").font(.karo(.title2))
                        Text(battleStatus).font(.subheadline.weight(.bold)).opacity(0.85).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer()
                    Image(systemName: "shield.lefthalf.filled").font(.title.weight(.black))
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(DepthButtonStyle(corner: 22, minHeight: 72))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("mod-battle")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 22)
        .background {
            SteppeScene()
                .clipShape(Layout.shape(36))
                .overlay(Layout.shape(36).strokeBorder(Color.cini, lineWidth: 3))
                .padding(.horizontal, -3)
                .padding(.top, -300) // yukarı çekince de gökyüzü sürsün
                .ignoresSafeArea(edges: .top)
        }
    }

    private var battleStatus: String {
        let stage = Campaign.stage(app.progress.campaign + 1)
        return "\(stage.region), durak \(stage.number): \(stage.foe.name)"
    }

    private var speech: String {
        if let line { return line }
        return app.dueCards.isEmpty ? "Kelime kuşananın yolu açık olur!" : "Defterinde \(app.dueCards.count) kelime seni bekliyor."
    }

    /// Kahraman kılıcını sallar ve ya bir söz söyler ya da bir kelime öğretir.
    private func talk() {
        swings += 1
        app.feedback.play(.tap)
        let cries = ["Söz kılıçtan keskindir!", "Bir harf bile cephe tutar!", "Harf Hırsızı mı? Gelsin bakalım!", "Bugün hangi kelimeyi fethedelim?", "Sakalım beyaz ama sözüm taze!"]
        if swings % 3 == 1 { line = (app.progress.hero == .ata ? cries : Array(cries.dropLast())).randomElement() } else if let m = app.bank?.meanings.randomElement() {
            line = "\(Turkish.upper(Spelling.display(m.word))): \(m.text)"
        }
    }

    private var notebookCard: some View {
        Button { showsNotebook = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "book.closed.fill").font(.title.weight(.bold)).foregroundColor(.mercan)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Defterim").font(.karo(.headline))
                    Text(app.dueCards.isEmpty ? "Bilemediklerin burada birikir" : "\(app.dueCards.count) kart tekrar istiyor").font(.footnote.weight(.semibold)).opacity(0.85)
                }
                Spacer(minLength: 0)
                if !app.dueCards.isEmpty { Text("\(app.dueCards.count)").font(.karo(.headline)).foregroundColor(.white).frame(minWidth: 32, minHeight: 32).background(Color(hex: 0xC4412E), in: Circle()) }
                Image(systemName: "chevron.right").font(.headline.weight(.heavy))
            }
        }
        .buttonStyle(DepthButtonStyle(face: .yuzey, edge: .cizgi, text: .murekkep, corner: 20, minHeight: 60, alignment: .leading))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("defter")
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
                                    .frame(width: 58, height: 58).background(Palette.forID(pack.id).gradient, in: Layout.shape(18)).ink(18)
                                Text(pack.title).font(.caption.weight(.bold)).foregroundColor(.murekkep).multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                            }
                            .frame(width: 92)
                            .padding(.vertical, 12)
                            .background(Color.yuzey, in: Layout.shape(22)).ink(22)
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
            .background(mode.palette.gradient, in: shape).ink(26)
            .background(shape.fill(Color.cini).offset(y: 6))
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

    /// Boş karolar yarı saydamdır; onlara mürekkep çizilmez.
    private var outline: Color { edge == .clear ? .white.opacity(0.4) : .cini }

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.58, weight: .black, design: .rounded))
            .foregroundColor(ink)
            .frame(width: size, height: size)
            .background(face, in: Layout.shape(size * 0.26))
            .overlay(Layout.shape(size * 0.26).strokeBorder(outline, lineWidth: max(1.5, size * 0.045)))
            .background(Layout.shape(size * 0.26).fill(edge).overlay(Layout.shape(size * 0.26).strokeBorder(outline, lineWidth: max(1.5, size * 0.045))).offset(y: size * 0.09))
    }
}

private struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text).font(.karo(.subheadline)).foregroundColor(.cini).multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.8)
            .padding(.horizontal, 18).padding(.vertical, 11)
            .frame(minHeight: 44)
            .background(Color.white, in: Layout.shape(20)).ink(20)
            .padding(.bottom, 12)
            .overlay(alignment: .bottom) { Tail().fill(.white).overlay(Tail().stroke(Color.cini, style: StrokeStyle(lineWidth: Layout.line, lineJoin: .round))).frame(width: 24, height: 15) }
            .id(text)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
            .animation(.spring(response: 0.35, dampingFraction: 0.6), value: text)
            .accessibilityIdentifier("kahraman-sozu")
    }

    /// Üstü açık olduğu için balonla birleşir.
    private struct Tail: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)) }
        }
    }
}

private struct WheelMotif: View {
    var body: some View {
        ZStack {
            Circle().fill(.white.opacity(0.18)).frame(width: 60, height: 60)
            ForEach(Array("SÖZ".enumerated()), id: \.offset) { i, letter in
                LetterTile(text: String(letter), size: 26).offset(Layout.circleOffset(slot: i, count: 3, radius: 24))
            }
        }
    }
}

private struct SearchMotif: View {
    var body: some View {
        ZStack {
            HStack(spacing: 3) { ForEach(Array("AVCI".enumerated()), id: \.offset) { LetterTile(text: String($1), size: 30, face: Color(hex: 0xFFF3D6), edge: Color(hex: 0xC79A55)) } }
            Image(systemName: "magnifyingglass").font(.system(size: 46, weight: .black)).foregroundColor(.kehribar).shadow(color: .cini, radius: 0, x: 1, y: 2).offset(x: 34, y: 6)
        }
    }
}

private struct LightningMotif: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "xmark.circle.fill").font(.system(size: 34, weight: .black)).foregroundColor(Color(hex: 0xFF8F73))
            Image(systemName: "bolt.fill").font(.system(size: 50, weight: .black)).foregroundColor(.kehribar).shadow(color: .cini, radius: 0, x: 2, y: 2)
            Image(systemName: "checkmark.circle.fill").font(.system(size: 34, weight: .black)).foregroundColor(Color(hex: 0x7BE0A6))
        }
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
        case .battle: BattleView(app: app)
        case .search: SearchView(app: app)
        case .lightning: LightningView(app: app)
        case .wheel: WheelView(app: app)
        case .hidden: HiddenView(app: app)
        case .quiz: QuizView(app: app, topicID: topicID)
        case .chain: ChainView(app: app)
        case .match: MatchView(app: app)
        }
    }
}
