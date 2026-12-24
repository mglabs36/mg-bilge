import BilgeCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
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
                    card(.wheel, status: app.wheelGame.map { "Bölüm \($0.puzzle.level), yarım kaldı" } ?? "Bölüm \(app.progress.wheelLevel)", order: 1)
                    card(.search, status: "Tabloda gizlenenleri bul", order: 2)
                    card(.hidden, status: hiddenStatus, order: 1)
                    card(.lightning, status: "60 saniye, doğru mu?", order: 2)
                    card(.quiz, status: "Anlamı bul", order: 2)
                    card(.chain, status: "Son harften devam", order: 3)
                }
                .padding(.horizontal, 16)
                // Tek kalan kart iki sütunu birden kaplar.
                card(.match, status: "Eş ve zıt anlam", order: 4).padding(.horizontal, 16)
                if !app.installed.isEmpty { topics }
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .background(Color.zemin.ignoresSafeArea())
        // Saat ve pil, temanın yazı rengiyle okunacak bir şeritte durur.
        .overlay(alignment: .top) { (scheme == .dark ? Color.cini : Color.kemik).frame(height: 0).background(scheme == .dark ? Color.cini : Color.kemik, ignoresSafeAreaEdges: .top) }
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
                .background(Color.cini, in: Layout.shape(12))
                Spacer(minLength: 0)
                if app.streak > 0 {
                    Label("\(app.streak)", systemImage: "flame.fill")
                        .font(.karo(.subheadline)).foregroundColor(.white)
                        .padding(.horizontal, 11).padding(.vertical, 7)
                        .background(Color(hex: 0xC4161C), in: Layout.shape(12))
                        .overlay(Layout.shape(12).strokeBorder(Color.cini, lineWidth: 2))
                        .accessibilityLabel("\(app.streak) günlük seri")
                }
                FeatherBadge(count: app.progress.feathers)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            Text("BİLGE").font(.karo(size: 74)).tracking(14).foregroundColor(.cini).padding(.leading, 14)
                .padding(.vertical, -10).padding(.top, 10)
                .accessibilityLabel("Bilge").accessibilityAddTraits(.isHeader)
            Motto(text: speech)
            Button(action: talk) { MascotView(size: 250, swings: swings, showsSun: false) }
                .buttonStyle(CardButtonStyle())
                .accessibilityLabel("\(app.progress.hero.title), dokununca konuşur")
                .accessibilityIdentifier("kahraman")
                .frame(maxWidth: .infinity)
                .overlay(alignment: .bottomTrailing) {
                    Button { showsWardrobe = true } label: {
                        Image(systemName: "tshirt.fill").font(.system(size: 20, weight: .black)).foregroundColor(.white)
                            .frame(width: 50, height: 50).background(Color.cini, in: Layout.shape(18))
                            .overlay(Layout.shape(18).strokeBorder(Color.kemik.opacity(0.6), lineWidth: 1.5))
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
                        Text("SÖZ SAVAŞI").font(.karo(.title))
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
            ShadowScene(color: Outfit.color(app.progress.outfit), sunHeight: 296, sunRadius: 142, ground: 132)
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
        return app.dueCards.isEmpty ? "Kelimeni kuşan." : "Defterinde \(app.dueCards.count) kelime seni bekliyor."
    }

    /// Kahraman kılıcını sallar ve ya bir söz söyler ya da bir kelime öğretir.
    private func talk() {
        swings += 1
        app.feedback.play(.tap)
        let cries = ["Söz kılıçtan keskindir.", "Kalkan kırılır, söz kalır.", "Harf Hırsızı bu gece uyumasın.", "Bir harf, bir cephe.", "Diz çökme. Kelimeni kuşan."]
        if swings % 3 == 1 { line = cries.randomElement() } else if let m = app.bank?.meanings.randomElement() {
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
                if !app.dueCards.isEmpty { Text("\(app.dueCards.count)").font(.karo(.headline)).foregroundColor(.white).frame(minWidth: 32, minHeight: 32).background(Color(hex: 0xC4161C), in: Circle()) }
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
            Text("Konular").font(.karo(.title3)).foregroundColor(.zeminUstu).padding(.horizontal, 20)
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

    private func card(_ mode: GameMode, status: String, order: Int) -> some View {
        Button { active = Launch(mode: mode) } label: {
            HStack(alignment: .top, spacing: 12) {
                Rectangle().fill(Color.kehribar).frame(width: 5, height: 46)
                VStack(alignment: .leading, spacing: 0) {
                    Text(Turkish.upper(mode.title)).font(.karo(.title3)).foregroundColor(.murekkep).lineLimit(1).minimumScaleFactor(0.6)
                    Text(status).font(.footnote.weight(.semibold)).foregroundColor(.soluk).lineLimit(2).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .overlay(alignment: .bottomTrailing) { Image(systemName: mode.symbol).font(.system(size: 22, weight: .black)).foregroundColor(.murekkep.opacity(0.28)).offset(y: 18) }
            .padding(.vertical, 14).padding(.trailing, 12)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
            .background(Color.yuzey, in: Layout.shape(24)).ink(24)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(mode.title). \(status)")
        .accessibilityIdentifier("mod-\(mode.rawValue)")
        .entrance(order)
    }
}

/// Keskin köşeli harf karosu.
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
            .font(.karo(size: size * 0.58))
            .foregroundColor(ink)
            .frame(width: size, height: size)
            .background(face, in: Layout.shape(size * 0.26))
            .overlay(Layout.shape(size * 0.26).strokeBorder(outline, lineWidth: max(1.5, size * 0.045)))
            .background(Layout.shape(size * 0.26).fill(edge).overlay(Layout.shape(size * 0.26).strokeBorder(outline, lineWidth: max(1.5, size * 0.045))).offset(y: size * 0.09))
    }
}

/// Kahramanın sözü: siyah şerit üstünde tek cümle.
private struct Motto: View {
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Rectangle().fill(Color.kehribar).frame(width: 4)
            Text(text).font(.subheadline.weight(.bold)).foregroundColor(.white).lineLimit(4).minimumScaleFactor(0.8).padding(.vertical, 9)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.trailing, 16)
        .background(Color.cini, in: Rectangle())
        .id(text)
        .transition(.opacity)
        .animation(.easeOut(duration: 0.2), value: text)
        .accessibilityIdentifier("kahraman-sozu")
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
