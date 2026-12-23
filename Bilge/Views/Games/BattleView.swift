import BilgeCore
import SwiftUI

struct BattleView: View {
    @StateObject private var model: BattleViewModel
    @EnvironmentObject private var app: AppModel

    init(app: AppModel) { _model = StateObject(wrappedValue: BattleViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .battle, title: model.game.map { "\($0.stage.region) \($0.stage.number)" } ?? "Sefer",
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.battleWord, title: "Güçlü bir kelime göster", action: model.hint),
                     reward: model.reward, resultDelay: 1.1, resultNote: note, learned: model.game?.words ?? [],
                     replayTitle: model.game?.isWon == true ? "Sıradaki durak" : "Yeniden savaş", replay: model.continueCampaign) {
            if let game = model.game { board(game) } else { CampaignMap(next: model.nextStage, start: model.start) }
        }
    }

    private var note: String? { model.game.map { $0.isWon ? "\($0.stage.foe.name) yenildi" : "\($0.stage.foe.name) bu kez kazandı" } }

    // MARK: Savaş alanı

    private func board(_ game: BattleGame) -> some View {
        GeometryReader { geo in
            let tile = min(68, (geo.size.width - 70) / 6, geo.size.height * 0.105)
            VStack(spacing: 10) {
                arena(game).frame(maxHeight: .infinity)
                Text(model.message).font(.karo(.subheadline)).foregroundColor(.murekkep).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .padding(.horizontal, 14)
                    .background(GameMode.battle.palette.surface, in: Layout.shape(14)).ink(14)
                    .accessibilityIdentifier("savas-mesaj")
                WisdomMeter(value: game.wisdom, isReady: game.canStrike && !model.isBusy, action: model.askQuestion)
                chosenWord(tile: tile)
                grid(size: tile)
                HStack(spacing: 10) {
                    Button(action: model.reshuffle) { Image(systemName: "arrow.triangle.2.circlepath").font(.title3.weight(.black)) }
                        .buttonStyle(SecondaryButtonStyle()).frame(width: 64)
                        .accessibilityLabel("Harfleri yenile, düşman bir kez vurur")
                        .accessibilityIdentifier("harf-yenile")
                    Button(action: model.attack) {
                        Label(model.power > 0 ? "Vur \(model.power)" : "Vur", systemImage: "bolt.fill").font(.karo(.title3)).monospacedDigit()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(model.selection.count < 3 || model.isBusy)
                    .accessibilityIdentifier("vur")
                    Button(action: model.clear) { Image(systemName: "delete.left.fill").font(.title3.weight(.black)) }
                        .buttonStyle(SecondaryButtonStyle()).frame(width: 64)
                        .accessibilityLabel("Seçimi temizle")
                        .accessibilityIdentifier("temizle")
                }
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .readableWidth()
        }
        .overlay { if let question = model.question { WisdomQuestion(question: question, chosen: model.chosen, answer: model.answer, done: model.strike) } }
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: model.question?.id)
    }

    private func arena(_ game: BattleGame) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                HealthBar(name: app.progress.hero.title, value: model.shownHealth, total: BattleGame.maxHealth, tint: Color(hex: 0x46C47F))
                HealthBar(name: game.stage.foe.name, value: model.shownFoeHealth, total: game.stage.health, tint: Color(hex: 0xFF6A4D))
            }
            GeometryReader { geo in
                let size = min(geo.size.width * 0.6, geo.size.height * 0.9)
                let isLost = model.shownHealth <= 0
                HStack(alignment: .bottom, spacing: 0) {
                    MascotView(mood: isLost ? .sad : model.shownFoeHealth <= 0 ? .happy : .calm, size: size * 0.9, swings: model.heroSwings)
                        .overlay(alignment: .top) { BlowText(blow: model.blow?.onFoe == false ? model.blow : nil) }
                        .frame(maxWidth: .infinity)
                        .zIndex(1)
                    FoeView(id: game.stage.foe.id, size: size * (game.stage.isBoss ? 1.05 : 0.92), isHit: model.isFoeHit, isDown: model.shownFoeHealth <= 0, strikes: model.foeStrikes)
                        .overlay(alignment: .top) { BlowText(blow: model.blow?.onFoe == true ? model.blow : nil) }
                        .frame(maxWidth: .infinity)
                }
                .frame(width: geo.size.width)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .background(alignment: .bottom) {
                    // Üstünde durdukları toprak
                    Ellipse().fill(GameMode.battle.palette.depth.opacity(0.7)).overlay(Ellipse().strokeBorder(Color.cini, lineWidth: 2.5))
                        .frame(width: geo.size.width, height: 46).offset(y: 14)
                }
            }
            .shake(on: model.foeStrikes)
        }
    }

    private func chosenWord(tile: CGFloat) -> some View {
        HStack(spacing: 5) {
            if model.selection.isEmpty {
                Text("Harflere dokunup kelime kur").font(.subheadline.weight(.bold)).foregroundColor(.white.opacity(0.85))
            }
            ForEach(model.selection, id: \.self) { id in
                if let t = model.tiles.first(where: { $0.id == id }) {
                    LetterTile(text: t.fogged > 0 ? "?" : Turkish.upper(t.letter), size: min(tile * 0.8, 300 / CGFloat(max(1, model.selection.count))))
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .frame(height: tile * 0.88)
        .shake(on: model.shakes)
        .animation(.spring(response: 0.25, dampingFraction: 0.65), value: model.selection)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Kurulan kelime \(model.game?.word(model.selection) ?? "")")
    }

    private func grid(size: CGFloat) -> some View {
        VStack(spacing: 10) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 7) {
                    ForEach(model.tiles.dropFirst(row * 6).prefix(6)) { tile in
                        BattleTile(tile: tile, size: size, isSelected: model.selection.contains(tile.id)) { model.tap(tile.id) }
                    }
                }
            }
        }
        .padding(.bottom, 4)
        .opacity(model.isBusy ? 0.75 : 1)
        .animation(.easeOut(duration: 0.2), value: model.isBusy)
    }
}

/// Savaş harfi: kilitli, sisli ya da yanıyor olabilir.
private struct BattleTile: View {
    let tile: BattleGame.Tile
    let size: CGFloat
    let isSelected: Bool
    let action: () -> Void

    private var face: Color { tile.locked > 0 ? Color(hex: 0x9A938F) : tile.burning > 0 ? Color(hex: 0xFF7A3D) : tile.fogged > 0 ? Color(hex: 0xBFD3E6) : Color(hex: 0xFFF3D6) }
    private var edge: Color { tile.locked > 0 ? Color(hex: 0x5F5955) : tile.burning > 0 ? Color(hex: 0xA8330F) : tile.fogged > 0 ? Color(hex: 0x7F9BB5) : Color(hex: 0xC79A55) }

    var body: some View {
        Button(action: action) {
            LetterTile(text: tile.fogged > 0 ? "?" : Turkish.upper(tile.letter), size: size, face: face, edge: edge, ink: .cini)
                .overlay(alignment: .topTrailing) { badge }
                .opacity(isSelected ? 0.35 : 1)
                .scaleEffect(isSelected ? 0.88 : 1)
        }
        .buttonStyle(CardButtonStyle())
        .disabled(tile.locked > 0)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isSelected)
        .animation(.easeInOut(duration: 0.3), value: tile)
        .accessibilityLabel(tile.fogged > 0 ? "Sisli harf" : Turkish.upper(tile.letter))
        .accessibilityValue(tile.locked > 0 ? "kilitli" : tile.burning > 0 ? "yanıyor, \(tile.burning) tur" : isSelected ? "seçili" : "")
        .accessibilityIdentifier("savas-harf-\(tile.id)")
    }

    @ViewBuilder private var badge: some View {
        if tile.locked > 0 { icon("lock.fill", .cini) } else if tile.burning > 0 { icon("flame.fill", Color(hex: 0xB3240C)) } else if tile.fogged > 0 { icon("cloud.fog.fill", Color(hex: 0x36506A)) }
    }

    private func icon(_ name: String, _ color: Color) -> some View {
        Image(systemName: name).font(.system(size: size * 0.24, weight: .black)).foregroundColor(.white)
            .padding(4).background(color, in: Circle()).offset(x: size * 0.1, y: -size * 0.1)
    }
}

private struct HealthBar: View {
    let name: String
    let value: Int
    let total: Int
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(name).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 4)
                Text("\(value)").monospacedDigit()
            }
            .font(.karo(.footnote)).foregroundColor(.white)
            Bar(fraction: Double(value) / Double(max(1, total)), tint: tint, track: .black.opacity(0.4), height: 14)
                .overlay(Capsule().strokeBorder(Color.cini, lineWidth: 2))
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), can \(value) / \(total)")
    }
}

/// Uçup giden hasar sayısı.
private struct BlowText: View {
    let blow: BattleViewModel.Blow?

    var body: some View {
        ZStack { if let blow { Flying(blow: blow).id(blow.id) } }.allowsHitTesting(false).accessibilityHidden(true)
    }

    private struct Flying: View {
        let blow: BattleViewModel.Blow
        @State private var isUp = false

        var body: some View {
            Text("-\(blow.text)")
                .font(.system(size: blow.isBig ? 58 : 42, weight: .black, design: .rounded))
                .foregroundColor(blow.onFoe ? .kehribar : Color(hex: 0xFF8F73))
                .shadow(color: .cini, radius: 0, x: 2, y: 3)
                .scaleEffect(isUp ? 1 : 0.4)
                .offset(y: isUp ? -14 : 40)
                .opacity(isUp ? 0 : 1)
                .onAppear { withAnimation(.easeOut(duration: 1.1)) { isUp = true } }
        }
    }
}

/// Üç taşı dolunca Bilgelik Vuruşu düğmesine dönüşür.
private struct WisdomMeter: View {
    let value: Int
    let isReady: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                ForEach(0..<BattleGame.wisdomGoal, id: \.self) { i in
                    Image(systemName: "sparkle").font(.headline.weight(.black)).foregroundColor(i < value ? .kehribar : .white.opacity(0.3))
                        .scaleEffect(i < value ? 1.15 : 0.9)
                }
                Text(value >= BattleGame.wisdomGoal ? "Bilgelik Vuruşu hazır, dokun!" : "Dört harf ve üstü Bilgelik doldurur")
                    .font(.karo(.footnote)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(value >= BattleGame.wisdomGoal ? Color(hex: 0x6A2FA0) : .black.opacity(0.28), in: Capsule())
            .overlay(Capsule().strokeBorder(value >= BattleGame.wisdomGoal ? Color.kehribar : .cini, lineWidth: 2.5))
        }
        .buttonStyle(CardButtonStyle())
        .allowsHitTesting(isReady)
        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: value)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel("Bilgelik \(value) / \(BattleGame.wisdomGoal)")
        .accessibilityHint(isReady ? "Soruyu aç" : "")
        .accessibilityIdentifier("bilgelik")
    }
}

private struct WisdomQuestion: View {
    let question: QuizQuestion
    let chosen: String?
    let answer: (String) -> Void
    let done: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    Label("Bilgelik Vuruşu", systemImage: "sparkles").font(.karo(.title2)).foregroundColor(.kehribar)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(question.kind.title).font(.karo(.subheadline)).foregroundColor(.soluk)
                        Text(Spelling.display(question.prompt)).font(.sozluk(.title3).weight(.semibold)).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
                    }
                    .panel(color: GameMode.battle.palette.surface)
                    ForEach(Array(question.options.enumerated()), id: \.element) { i, option in
                        let isAnswer = chosen != nil && option == question.answer, isMistake = option == chosen && !isAnswer
                        Button { answer(option) } label: { Text(Spelling.display(option)).multilineTextAlignment(.leading) }
                            .buttonStyle(DepthButtonStyle(face: isAnswer ? Color(hex: 0x16834A) : isMistake ? Color(hex: 0x7A1F2B) : GameMode.battle.palette.surface,
                                                          edge: isAnswer ? Color(hex: 0x0C5A31) : isMistake ? Color(hex: 0x3A0A12) : GameMode.battle.palette.surfaceEdge,
                                                          text: isAnswer || isMistake ? .white : .murekkep, alignment: .leading))
                            .allowsHitTesting(chosen == nil)
                            .accessibilityIdentifier("bilgelik-sik-\(i)")
                    }
                    if let chosen {
                        Text(question.explanation).font(.sozluk(.body)).foregroundColor(.white).multilineTextAlignment(.center)
                        Button(chosen == question.answer ? "Bütün gücünle vur" : "Vur", action: done).buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("bilgelik-vur")
                    }
                }
                .padding(20)
                .padding(.top, 30)
                .readableWidth()
            }
        }
        .transition(.scale(scale: 0.85).combined(with: .opacity))
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: Sefer haritası

private struct CampaignMap: View {
    let next: Int
    let start: (Int) -> Void

    /// Yirmi durak bitince aynı bölgeler daha güçlü düşmanlarla sürer.
    private var offset: Int { (next - 1) / Campaign.length * Campaign.length }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    ForEach(Array(Campaign.regions.enumerated()), id: \.offset) { i, region in
                        let first = offset + i * Campaign.stagesPerRegion + 1
                        RegionCard(name: region.name, foe: region.foe, stages: first..<(first + Campaign.stagesPerRegion), next: next, start: start)
                            .id(i)
                            .entrance(min(i, 3))
                    }
                }
                .padding(16)
                .readableWidth()
            }
            .onAppear { proxy.scrollTo((next - 1 - offset) / Campaign.stagesPerRegion, anchor: .center) }
        }
        .safeAreaInset(edge: .bottom) {
            Button { start(next) } label: { Label("Durak \(next): savaşa gir", systemImage: "shield.fill") }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20).padding(.bottom, 12)
                .readableWidth()
                .accessibilityIdentifier("basla")
        }
    }
}

private struct RegionCard: View {
    let name: String
    let foe: Foe
    let stages: Range<Int>
    let next: Int
    let start: (Int) -> Void

    private var isOpen: Bool { next >= stages.lowerBound }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                FoeView(id: foe.id, size: 92, isStill: true).saturation(isOpen ? 1 : 0).opacity(isOpen ? 1 : 0.55)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.karo(.title3)).foregroundColor(.murekkep)
                    Text(foe.name).font(.subheadline.weight(.bold)).foregroundColor(.mercan)
                    Text(foe.threat).font(.footnote.weight(.semibold)).foregroundColor(.soluk)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 0) {
                ForEach(Array(stages), id: \.self) { n in
                    if n > stages.lowerBound { Capsule().fill(n <= next ? Color.kehribar : .cizgi).frame(height: 5) }
                    node(n)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .panel(padding: 14, color: GameMode.battle.palette.surface)
    }

    private func node(_ n: Int) -> some View {
        let isDone = n < next, isCurrent = n == next, isBoss = n % Campaign.stagesPerRegion == 0
        let size: CGFloat = isBoss ? 58 : 48
        return Button { start(n) } label: {
            ZStack {
                Circle().fill(isCurrent ? Color.kehribar : isDone ? Color(hex: 0x16834A) : Color.cizgi)
                Circle().strokeBorder(Color.cini, lineWidth: 2.5)
                if isDone { Image(systemName: "checkmark").font(.headline.weight(.black)).foregroundColor(.white) } else if isBoss {
                    Image(systemName: "crown.fill").font(.headline.weight(.black)).foregroundColor(isCurrent ? .kehribarUstu : .soluk)
                } else { Text("\(n)").font(.karo(.headline)).foregroundColor(isCurrent ? .kehribarUstu : .soluk) }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(CardButtonStyle())
        .disabled(n > next)
        .accessibilityLabel("Durak \(n)\(isBoss ? ", bölge başı" : "")\(isDone ? ", geçildi" : isCurrent ? ", sıradaki" : ", kapalı")")
        .accessibilityIdentifier("durak-\(n)")
    }
}
