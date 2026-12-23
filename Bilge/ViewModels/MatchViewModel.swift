import BilgeCore
import SwiftUI

@MainActor
final class MatchViewModel: ObservableObject {
    @Published var relation: MatchGame.Relation = .synonym
    @Published private(set) var game: MatchGame?
    @Published private(set) var reward: RewardSummary?
    @Published private(set) var selected: String?
    @Published private(set) var wrong: String?

    private let app: AppModel

    init(app: AppModel) { self.app = app }

    var hasProgress: Bool { reward == nil && !(game?.matched.isEmpty ?? true) }

    func start() {
        guard let bank = app.bank else { return }
        var rng = SystemRandomNumberGenerator()
        let game = MatchGame(relation: relation, bank: bank, using: &rng)
        guard !game.pairs.isEmpty else { app.show("Eşleştirme hazırlanamadı.", .error); return }
        reward = nil
        selected = nil
        wrong = nil
        self.game = game
    }

    func chooseLeft(_ word: String) {
        selected = selected == word ? nil : word
        wrong = nil
        app.feedback.play(.tap)
    }

    func chooseRight(_ word: String) {
        guard var game else { return }
        guard let left = selected else { app.show("Önce soldan bir kelime seç."); return }
        let isRight = game.tryMatch(left: left, right: word)
        self.game = game
        selected = isRight ? nil : selected
        wrong = isRight ? nil : word
        app.feedback.play(isRight ? .correct : .wrong)
        finishIfNeeded()
    }

    func hint() {
        guard var game, !game.isComplete, app.spend(HintCost.matchPair) else { return }
        _ = game.revealPair()
        self.game = game
        selected = nil
        wrong = nil
        app.feedback.play(.bonus)
        finishIfNeeded()
    }

    private func finishIfNeeded() {
        guard let game, game.isComplete, reward == nil else { return }
        reward = app.finish(game.result)
    }
}
