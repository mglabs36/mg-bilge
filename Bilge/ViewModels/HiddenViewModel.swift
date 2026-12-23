import BilgeCore
import SwiftUI

@MainActor
final class HiddenViewModel: ObservableObject {
    @Published private(set) var game: HiddenGame?
    @Published private(set) var typed = ""
    @Published private(set) var reward: RewardSummary?
    @Published private(set) var shakes = 0

    private let app: AppModel

    /// Bugünün kelimesi bitmediyse onunla, bittiyse alıştırmayla açılır.
    init(app: AppModel) {
        self.app = app
        if let saved = app.dailyHidden {
            game = saved.isOver ? practiceGame() : saved
        } else {
            game = app.bank.flatMap { HiddenGenerator(bank: $0).daily(app.today) }
            app.dailyHidden = game
        }
    }

    var shareText: String? { game.flatMap { $0.isOver ? $0.shareText(day: app.today) : nil } }
    var hasProgress: Bool { reward == nil && game?.isDaily == false && !(game?.guesses.isEmpty ?? true) }

    func startPractice() {
        reward = nil
        typed = ""
        game = practiceGame()
    }

    private func practiceGame() -> HiddenGame? {
        var rng = SystemRandomNumberGenerator()
        return app.bank.flatMap { HiddenGenerator(bank: $0).practice(using: &rng) }
    }

    func type(_ letter: Character) {
        guard reward == nil, typed.count < HiddenGame.length else { return }
        typed.append(letter)
        app.feedback.play(.tap)
    }

    func deleteLast() {
        guard !typed.isEmpty else { return }
        typed.removeLast()
        app.feedback.play(.tap)
    }

    func submit() {
        guard var game, let bank = app.bank, reward == nil else { return }
        do {
            try game.submit(typed, bank: bank)
            typed = ""
            update(game)
            if game.isOver { reward = app.finish(game.result) } else { app.feedback.play(.tap) }
        } catch {
            shakes += 1
            app.feedback.play(.wrong)
            app.show(error.localizedDescription)
        }
    }

    func hint() {
        guard var game, !game.isOver else { return }
        guard game.revealPosition() != nil else { app.show("Açılacak harf kalmadı."); return }
        guard app.spend(HintCost.revealLetter) else { return }
        update(game)
        app.feedback.play(.bonus)
    }

    private func update(_ game: HiddenGame) {
        self.game = game
        if game.isDaily { app.dailyHidden = game }
    }
}
