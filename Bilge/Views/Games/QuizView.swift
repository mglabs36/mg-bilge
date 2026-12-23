import BilgeCore
import SwiftUI

struct QuizView: View {
    @StateObject private var model: QuizViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(app: AppModel) { _model = StateObject(wrappedValue: QuizViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .quiz, title: model.game.map { "\(min($0.index + 1, $0.questions.count)) / \($0.questions.count)" } ?? GameMode.quiz.title,
                     hasProgress: model.hasProgress,
                     hint: model.game?.canUseHint == true ? .init(cost: HintCost.fiftyFifty, title: "İki yanlış şıkkı ele", action: model.hint) : nil,
                     reward: model.reward, replayTitle: "Yeni tur", replay: model.start) {
            if let game = model.game, let question = game.current { board(game, question) } else {
                StartPanel(mode: .quiz, start: model.start) { DifficultyPicker(level: $model.level) }
            }
        }
        .onChange(of: scenePhase) { model.timer.isPaused = $0 != .active }
        .onDisappear { model.timer.stop() }
    }

    private func board(_ game: QuizGame, _ question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                if model.isTimed { TimerBar(timer: model.timer) }
                HStack {
                    Text("\(game.score) puan").monospacedDigit()
                    Spacer()
                    if game.multiplier > 1 {
                        Label("×\(game.multiplier)", systemImage: "flame.fill").foregroundColor(.kehribar)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .font(.karo(.subheadline)).foregroundColor(.white)
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: game.multiplier)
            }
            .padding(.horizontal, 20).padding(.top, 4)
            .readableWidth()
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(question.kind.rawValue).font(.karo(.subheadline)).foregroundColor(.soluk)
                        Text(question.prompt)
                            .font(.sozluk(.title2).weight(.semibold))
                            .foregroundColor(.murekkep)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("soru")
                    }
                    .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
                    .panel(padding: 20, color: GameMode.quiz.palette.surface)
                    VStack(spacing: 11) {
                        ForEach(Array(question.options.enumerated()), id: \.element) { i, text in
                            option(text, index: i, game: game, question: question).entrance(i)
                        }
                    }
                    if game.isAnswered { feedback(game, question).transition(.move(edge: .bottom).combined(with: .opacity)) }
                }
                .padding(20)
                .readableWidth()
                .id(game.index)
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: game.isAnswered)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: game.index)
        }
        .safeAreaInset(edge: .bottom) {
            if game.isAnswered {
                Button(game.index + 1 == game.questions.count ? "Sonucu gör" : "Sıradaki soru", action: model.next)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                    .readableWidth()
                    .accessibilityIdentifier("siradaki")
            }
        }
    }

    private func option(_ text: String, index: Int, game: QuizGame, question: QuizQuestion) -> some View {
        let isAnswer = game.isAnswered && text == question.answer
        let isMistake = game.isAnswered && text == game.chosen && !isAnswer
        let isRemoved = game.removed.contains(text)
        return Button { model.answer(text) } label: {
            HStack(spacing: 12) {
                Text(text).font(.body.weight(.bold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isAnswer { Image(systemName: "checkmark.circle.fill").transition(.scale) }
                if isMistake { Image(systemName: "xmark.circle.fill").transition(.scale) }
            }
        }
        .buttonStyle(DepthButtonStyle(face: isAnswer ? Color(hex: 0x16834A) : isMistake ? Color(hex: 0x3A0A12) : GameMode.quiz.palette.surface,
                                      edge: isAnswer ? Color(hex: 0x0C5A31) : isMistake ? Color(hex: 0x1F0408) : GameMode.quiz.palette.surfaceEdge,
                                      text: isAnswer || isMistake ? .white : .murekkep, minHeight: 58, alignment: .leading))
        .opacity(isRemoved ? 0.35 : 1)
        .scaleEffect(isAnswer ? 1.03 : 1)
        .shake(on: isMistake ? 1 : 0)
        .allowsHitTesting(!game.isAnswered && !isRemoved)
        .accessibilityIdentifier("sik-\(index)")
    }

    private func feedback(_ game: QuizGame, _ question: QuizQuestion) -> some View {
        let isRight = game.chosen == question.answer
        return HStack(alignment: .top, spacing: 14) {
            OwlView(mood: isRight ? .happy : .sad, size: 62)
            VStack(alignment: .leading, spacing: 4) {
                Text(isRight ? "Doğru!" : game.chosen == nil ? "Süre doldu" : "Olmadı")
                    .font(.karo(.headline)).foregroundColor(isRight ? .dogru : .mercan)
                Text(question.explanation).font(.sozluk(.body)).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
            }
        }
        .panel(color: GameMode.quiz.palette.surface)
        .accessibilityElement(children: .combine)
    }
}
