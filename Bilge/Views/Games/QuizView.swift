import BilgeCore
import SwiftUI

struct QuizView: View {
    @StateObject private var model: QuizViewModel
    @Environment(\.scenePhase) private var scenePhase

    @EnvironmentObject private var app: AppModel

    init(app: AppModel, topicID: String? = nil, isReview: Bool = false) {
        _model = StateObject(wrappedValue: QuizViewModel(app: app, topicID: topicID, isReview: isReview))
    }

    var body: some View {
        GameScaffold(mode: .quiz, title: model.game.map { "\(min($0.index + 1, $0.questions.count)) / \($0.questions.count)" } ?? GameMode.quiz.title,
                     hasProgress: model.hasProgress,
                     hint: model.game?.canUseHint == true ? .init(cost: HintCost.fiftyFifty, title: "İki yanlış şıkkı ele", action: model.hint) : nil,
                     reward: model.reward, resultNote: model.isReview ? "Defter tekrarı" : model.topicTitle, replayTitle: "Yeni tur", replay: model.start) {
            if let game = model.game, let question = game.current { board(game, question) } else {
                StartPanel(mode: .quiz, start: model.start) {
                    TopicPicker(topics: app.installed, selection: $model.topicID)
                    DifficultyPicker(level: $model.level)
                }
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
                        Label("×\(game.multiplier)", systemImage: "flame.fill").foregroundColor(Color(hex: 0xFFD9A0))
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
                        Text(question.kind.title).font(.karo(.subheadline)).foregroundColor(.soluk)
                        Text(Spelling.display(question.prompt))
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
                Text(Spelling.display(text)).font(.body.weight(.bold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isAnswer { Image(systemName: "checkmark.circle.fill").transition(.scale) }
                if isMistake { Image(systemName: "xmark.circle.fill").transition(.scale) }
            }
        }
        .buttonStyle(DepthButtonStyle(face: isAnswer ? Color(hex: 0x1F6B3A) : isMistake ? Color(hex: 0x3A0A12) : GameMode.quiz.palette.surface,
                                      edge: isAnswer ? Color(hex: 0x0F3F20) : isMistake ? Color(hex: 0x1F0408) : GameMode.quiz.palette.surfaceEdge,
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
            MascotView(mood: isRight ? .happy : .sad, size: 62)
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

/// Konu seçimi: karışık ya da indirilen paketlerden biri.
struct TopicPicker: View {
    let topics: [InstalledPack]
    @Binding var selection: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Konu").font(.karo(.headline)).foregroundColor(.murekkep)
            if topics.isEmpty {
                Text("Tek konuyla oynamak için Ayarlar'dan kelime paketi indir.").font(.subheadline).foregroundColor(.soluk)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            chip("Karışık", "shuffle", nil)
                            ForEach(topics) { chip($0.title, $0.symbol, $0.id) }
                        }
                        .padding(.bottom, 2)
                    }
                    .onAppear { proxy.scrollTo(selection ?? "", anchor: .center) }
                }
            }
        }
    }

    private func chip(_ title: String, _ symbol: String, _ id: String?) -> some View {
        let isOn = selection == id
        return Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { selection = id } } label: {
            Label(title, systemImage: symbol).font(.karo(.subheadline)).lineLimit(1)
        }
        .buttonStyle(DepthButtonStyle(face: isOn ? .kehribar : .zemin, edge: isOn ? .kehribarAlt : .cizgi, text: isOn ? .kehribarUstu : .murekkep, corner: 14, minHeight: 46))
        .fixedSize()
        .id(id ?? "")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("konu-\(id ?? "karisik")")
    }
}
