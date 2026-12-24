import BilgeCore
import SwiftUI

struct ChainView: View {
    @StateObject private var model: ChainViewModel
    @FocusState private var isTyping: Bool
    @Environment(\.scenePhase) private var scenePhase

    init(app: AppModel) { _model = StateObject(wrappedValue: ChainViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .chain, title: model.game.map { "\($0.score) puan" } ?? GameMode.chain.title,
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.suggestWord, title: "Kelime öner", action: model.hint),
                     reward: model.reward, learned: (model.game?.links.map(\.word) ?? []).reversed(),
                     replayTitle: "Yeni zincir", replay: begin) {
            if let game = model.game { board(game) } else {
                StartPanel(mode: .chain, start: begin) { DifficultyPicker(level: $model.level) }
            }
        }
        .onChange(of: scenePhase) { model.timer.isPaused = $0 != .active }
        .onDisappear { model.timer.stop() }
    }

    private func begin() {
        model.start()
        isTyping = true
    }

    private func board(_ game: ChainGame) -> some View {
        VStack(spacing: 0) {
            if model.isTimed { TimerBar(timer: model.timer).padding(.horizontal, 20).padding(.top, 4) }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(game.links) { bubble($0).id($0.id) }
                        if model.isBilgeThinking {
                            HStack(alignment: .bottom, spacing: 8) { MascotView(size: 40); TypingDots(); Spacer() }.transition(.opacity)
                        }
                    }
                    .padding(20)
                    .readableWidth()
                    .animation(.spring(response: 0.4, dampingFraction: 0.65), value: game.links)
                }
                .clipped()
                .onChange(of: game.links.count) { count in withAnimation { proxy.scrollTo(count - 1, anchor: .bottom) } }
                .onChange(of: isTyping) { _ in if let last = game.links.last { proxy.scrollTo(last.id, anchor: .bottom) } }
            }
            input(game)
        }
    }

    /// Kelimenin sonraki halkayı başlatan harfi renkle vurgulanır.
    private func bubble(_ link: ChainGame.Link) -> some View {
        let next = ChainGame.nextLetter(after: link.word).flatMap { link.word.lastIndex(of: $0) } ?? link.word.startIndex
        let word = Text(Turkish.upper(String(link.word[..<next])))
            + Text(Turkish.upper(link.word[next])).foregroundColor(link.byPlayer ? Color(hex: 0xFFD9A0) : .mercan)
            + Text(Turkish.upper(String(link.word[link.word.index(after: next)...])))
        return HStack(alignment: .bottom, spacing: 8) {
            if link.byPlayer { Spacer(minLength: 40) } else { MascotView(size: 40, isStill: true) }
            word.font(.karo(.title3))
                .foregroundColor(link.byPlayer ? .kehribarUstu : .murekkep)
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(link.byPlayer ? Color.kehribar : GameMode.chain.palette.surface, in: Layout.shape(18))
                .background(Layout.shape(18).fill(link.byPlayer ? Color.kehribarAlt : GameMode.chain.palette.surfaceEdge).offset(y: 4))
                .accessibilityLabel("\(link.byPlayer ? "Sen" : "Bilge"): \(link.word)")
            if !link.byPlayer { Spacer(minLength: 40) }
        }
        .transition(.asymmetric(insertion: .scale(scale: 0.5, anchor: link.byPlayer ? .bottomTrailing : .bottomLeading).combined(with: .opacity), removal: .identity))
    }

    private func input(_ game: ChainGame) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                TextField(game.requiredLetter.map { "\(Turkish.upper($0)) ile başla" } ?? "", text: $model.typed)
                    .font(.karo(.title3))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.send)
                    .focused($isTyping)
                    .onSubmit { model.submit(); isTyping = true }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 52)
                    .foregroundColor(.murekkep)
                    .environment(\.colorScheme, .light)
                    .background(GameMode.chain.palette.surface, in: Layout.shape(16))
                    .shake(on: model.shakes)
                    .accessibilityIdentifier("kelime-alani")
                Button(action: model.submit) {
                    Image(systemName: "arrow.up").font(.title3.weight(.bold)).foregroundColor(.kehribarUstu)
                        .frame(width: 52, height: 52).background(Color.kehribar, in: Layout.shape(16)).background(Layout.shape(16).fill(Color.kehribarAlt).offset(y: 4))
                }
                .disabled(model.typed.isEmpty || model.isBilgeThinking)
                .accessibilityLabel("Gönder")
                .accessibilityIdentifier("zincir-gonder")
            }
            Button("Zinciri bitir", action: model.finish).font(.subheadline.weight(.bold)).foregroundColor(.white).frame(minHeight: 40)
                .accessibilityIdentifier("zincir-bitir")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .readableWidth()
    }
}

/// Bilge düşünürken zıplayan üç nokta.
private struct TypingDots: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: FrameRate.interval(24))) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    let hop: Double = max(0, Foundation.sin(time * 7 - Double(i) * 0.8))
                    Rectangle().fill(Color.soluk).frame(width: 9, height: 9).offset(y: CGFloat(-7 * hop))
                }
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 19)
        .background(GameMode.chain.palette.surface, in: Layout.shape(18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bilge düşünüyor")
    }
}
