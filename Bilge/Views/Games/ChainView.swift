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
                     reward: model.reward, learned: model.game?.links.map(\.word) ?? [],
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
                            HStack { ProgressView().padding(14).accessibilityLabel("Bilge düşünüyor"); Spacer() }
                        }
                    }
                    .padding(20)
                    .readableWidth()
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
            + Text(Turkish.upper(link.word[next])).foregroundColor(link.byPlayer ? .kehribar : .mercan)
            + Text(Turkish.upper(String(link.word[link.word.index(after: next)...])))
        return HStack {
            if link.byPlayer { Spacer(minLength: 40) }
            word.font(.karo(.title3))
                .foregroundColor(link.byPlayer ? .white : .murekkep)
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(link.byPlayer ? Color(red: 0.11, green: 0.24, blue: 0.62) : Color.yuzey,
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityLabel("\(link.byPlayer ? "Sen" : "Bilge"): \(link.word)")
            if !link.byPlayer { Spacer(minLength: 40) }
        }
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
                    .background(Color.yuzey, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.cizgi, lineWidth: 1.5))
                    .shake(on: model.shakes)
                    .accessibilityIdentifier("kelime-alani")
                Button(action: model.submit) {
                    Image(systemName: "arrow.up").font(.title3.weight(.bold)).foregroundColor(.kobaltUstu)
                        .frame(width: 52, height: 52).background(Color.kobalt, in: Circle())
                }
                .disabled(model.typed.isEmpty || model.isBilgeThinking)
                .accessibilityLabel("Gönder")
                .accessibilityIdentifier("zincir-gonder")
            }
            Button("Zinciri bitir", action: model.finish).font(.subheadline.weight(.semibold)).frame(minHeight: 36)
                .accessibilityIdentifier("zincir-bitir")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .readableWidth()
    }
}
