import BilgeCore
import SwiftUI

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var level: Difficulty = .easy
    @Published var topicID: String?
    @Published private(set) var game: SearchGame?
    @Published private(set) var reward: RewardSummary?
    /// Son bulunan kelime; anlamı ekranda gösterilir.
    @Published private(set) var last: Meaning?
    @Published private(set) var shakes = 0

    private let app: AppModel

    init(app: AppModel) { self.app = app }

    var hasProgress: Bool { reward == nil && !(game?.found.isEmpty ?? true) }

    func start() {
        guard let bank = app.bank else { return }
        var rng = SystemRandomNumberGenerator()
        guard let game = SearchGame(bank: bank, level: level, topic: app.topic(topicID), using: &rng) else {
            app.show("Tablo hazırlanamadı. Yeniden dene.", .error)
            return
        }
        reward = nil
        last = nil
        self.game = game
    }

    func select(from a: SearchGame.Cell, to b: SearchGame.Cell) {
        guard var game, reward == nil, a != b else { return }
        guard let word = game.select(from: a, to: b) else {
            shakes += 1
            app.feedback.play(.wrong)
            return
        }
        found(word, in: game)
    }

    func hint() {
        guard var game, !game.isComplete, app.spend(HintCost.searchWord), let word = game.reveal() else { return }
        found(word, in: game)
    }

    private func found(_ word: String, in game: SearchGame) {
        self.game = game
        last = app.meaning(of: word, topicID: topicID)
        app.feedback.play(.correct)
        if game.isComplete { reward = app.finish(game.result) }
    }
}
