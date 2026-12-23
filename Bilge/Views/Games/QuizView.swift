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
            if model.isTimed { TimerBar(timer: model.timer).padding(.horizontal, 20).padding(.top, 4) }
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text(question.kind.rawValue).foregroundColor(.soluk)
                        Spacer()
                        Text("\(game.score) puan").foregroundColor(.murekkep).monospacedDigit()
                        if game.multiplier > 1 { Text("×\(game.multiplier)").foregroundColor(.mercan) }
                    }
                    .font(.karo(.subheadline))
                    Text(question.prompt)
                        .font(.sozluk(.title2).weight(.medium))
                        .foregroundColor(.murekkep)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                        .accessibilityIdentifier("soru")
                    VStack(spacing: 10) {
                        ForEach(Array(question.options.enumerated()), id: \.element) { i, text in
                            option(text, index: i, game: game, question: question)
                        }
                    }
                    if game.isAnswered { feedback(game, question) }
                }
                .padding(20)
                .readableWidth()
            }
            .animation(.easeOut(duration: 0.2), value: game.isAnswered)
        }
        .safeAreaInset(edge: .bottom) {
            if game.isAnswered {
                Button(game.index + 1 == game.questions.count ? "Sonucu gör" : "Sıradaki soru", action: model.next)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(20)
                    .readableWidth()
                    .background(Color.zemin)
                    .accessibilityIdentifier("siradaki")
            }
        }
    }

    private func option(_ text: String, index: Int, game: QuizGame, question: QuizQuestion) -> some View {
        let isAnswer = game.isAnswered && text == question.answer
        let isMistake = game.isAnswered && text == game.chosen && !isAnswer
        let isRemoved = game.removed.contains(text)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button { model.answer(text) } label: {
            HStack(spacing: 12) {
                Text(text).font(.body.weight(.semibold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isAnswer { Image(systemName: "checkmark.circle.fill") }
                if isMistake { Image(systemName: "xmark.circle.fill") }
            }
            .foregroundColor(isAnswer ? .turkuazUstu : isMistake ? .mercan : .murekkep)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(isAnswer ? Color.turkuaz : Color.yuzey, in: shape)
            .overlay(shape.strokeBorder(isMistake ? Color.mercan : isAnswer ? Color.clear : Color.cizgi, lineWidth: isMistake ? 2.5 : 1.5))
            .opacity(isRemoved ? 0.3 : 1)
        }
        .buttonStyle(TileButtonStyle())
        .disabled(game.isAnswered || isRemoved)
        .accessibilityIdentifier("sik-\(index)")
    }

    private func feedback(_ game: QuizGame, _ question: QuizQuestion) -> some View {
        let isRight = game.chosen == question.answer
        return VStack(alignment: .leading, spacing: 6) {
            Text(isRight ? "Doğru" : game.chosen == nil ? "Süre doldu" : "Yanlış")
                .font(.karo(.headline)).foregroundColor(isRight ? .turkuaz : .mercan)
            Text(question.explanation).font(.sozluk(.body)).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
        }
        .panel()
        .accessibilityElement(children: .combine)
    }
}
