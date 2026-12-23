import BilgeCore
import SwiftUI

@MainActor
final class LightningViewModel: ObservableObject {
    private static let untimedClaims = 20

    @Published var level: Difficulty = .easy
    @Published private(set) var game: LightningGame?
    @Published private(set) var reward: RewardSummary?
    /// Son yanıt: doğru mu ve doğrusu ne.
    @Published private(set) var last: (isRight: Bool, text: String)?
    @Published private(set) var shakes = 0
    let timer = RoundTimer()

    private let app: AppModel

    init(app: AppModel) { self.app = app }

    var isTimed: Bool { app.settings.timed }
    var hasProgress: Bool { game != nil && reward == nil }

    func start() {
        guard let bank = app.bank else { return }
        var rng = SystemRandomNumberGenerator()
        reward = nil
        last = nil
        game = LightningGame(bank: bank, level: level, count: isTimed ? 60 : Self.untimedClaims, using: &rng)
        if isTimed { timer.start(LightningGame.seconds) { [weak self] in self?.finish() } }
    }

    func answer(_ saysTrue: Bool) {
        guard var game, reward == nil, let claim = game.current else { return }
        let isRight = game.answer(saysTrue)
        self.game = game
        app.note(claim.question, isCorrect: isRight)
        app.feedback.play(isRight ? .correct : .wrong)
        last = (isRight, claim.question.explanation)
        if !isRight {
            shakes += 1
            if isTimed { timer.subtract(LightningGame.penalty) }
        }
        if game.current == nil { finish() }
    }

    private func finish() {
        timer.stop()
        guard let game, reward == nil else { return }
        reward = app.finish(game.result)
    }
}
