import BilgeCore
import SwiftUI

@MainActor
final class QuizViewModel: ObservableObject {
    static let secondsPerQuestion = 20.0

    @Published var level: Difficulty = .easy
    /// Seçili konu paketi; nil ise karışık.
    @Published var topicID: String?
    @Published private(set) var game: QuizGame?
    @Published private(set) var reward: RewardSummary?
    let timer = RoundTimer()

    /// Defterden tekrar turu mu?
    let isReview: Bool
    private let app: AppModel

    init(app: AppModel, topicID: String? = nil, isReview: Bool = false) {
        self.app = app
        self.topicID = topicID
        self.isReview = isReview
        if isReview { start() }
    }

    var topicTitle: String? { app.topic(topicID)?.title }

    var isTimed: Bool { app.settings.timed }
    var hasProgress: Bool { game != nil && reward == nil }

    func start() {
        guard let bank = app.bank else { return }
        var rng = SystemRandomNumberGenerator()
        let generator = QuizGenerator(bank: bank)
        var questions = isReview ? generator.review(Array(app.dueCards.prefix(QuizGenerator.questionCount)), using: &rng) : []
        if questions.isEmpty { questions = generator.questions(level: level, topic: app.topic(topicID), using: &rng) }
        guard !questions.isEmpty else { app.show("Soru hazırlanamadı. Kelime paketlerini güncellemeyi dene.", .error); return }
        reward = nil
        game = QuizGame(questions: questions)
        startTimer()
    }

    func answer(_ option: String?) {
        guard var game, !game.isAnswered else { return }
        let left = isTimed ? timer.fraction : 0
        timer.stop()
        let question = game.current
        let isCorrect = game.answer(option, timeLeft: left)
        if let question { app.note(question, isCorrect: isCorrect) }
        self.game = game
        app.feedback.play(isCorrect ? .correct : .wrong)
    }

    func next() {
        guard var game else { return }
        game.next()
        self.game = game
        if game.isOver { reward = app.finish(game.result) } else { startTimer() }
    }

    func hint() {
        guard var game, game.canUseHint, app.spend(HintCost.fiftyFifty) else { return }
        game.removeTwoOptions()
        self.game = game
        app.feedback.play(.bonus)
    }

    private func startTimer() {
        guard isTimed else { return }
        timer.start(Self.secondsPerQuestion) { [weak self] in self?.answer(nil) }
    }
}
