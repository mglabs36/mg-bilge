import BilgeCore
import SwiftUI

@MainActor
final class ChainViewModel: ObservableObject {
    @Published var level: Difficulty = .easy
    @Published var typed = ""
    @Published private(set) var game: ChainGame?
    @Published private(set) var reward: RewardSummary?
    @Published private(set) var shakes = 0
    @Published private(set) var isBilgeThinking = false
    let timer = RoundTimer()

    private let app: AppModel
    private var replyTask: Task<Void, Never>?

    init(app: AppModel) { self.app = app }

    var isTimed: Bool { app.settings.timed }
    var hasProgress: Bool { game != nil && reward == nil }

    func start() {
        guard let bank = app.bank else { return }
        var rng = SystemRandomNumberGenerator()
        reward = nil
        typed = ""
        game = ChainGame(bank: bank, level: level, using: &rng)
        startTimer()
    }

    func submit() {
        guard var game, !isBilgeThinking, reward == nil else { return }
        do {
            try game.play(typed)
            typed = ""
            timer.stop()
            self.game = game
            app.feedback.play(.correct)
            reply()
        } catch {
            shakes += 1
            app.feedback.play(.wrong)
            app.show(error.localizedDescription)
        }
    }

    func hint() {
        guard var game, !isBilgeThinking, reward == nil else { return }
        var rng = SystemRandomNumberGenerator()
        guard let word = game.suggestion(using: &rng) else { app.show("Bu harfle önerecek kelimem kalmadı."); return }
        guard app.spend(HintCost.suggestWord) else { return }
        self.game = game
        typed = word
        app.feedback.play(.bonus)
    }

    /// Süre dolunca ya da oyuncu isteyince tur biter; söylenen kelimeler sayılır.
    func finish() {
        replyTask?.cancel()
        timer.stop()
        isBilgeThinking = false
        guard let game, reward == nil else { return }
        reward = app.finish(game.result)
    }

    private func reply() {
        isBilgeThinking = true
        replyTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard let self, !Task.isCancelled, var game = self.game else { return }
            self.isBilgeThinking = false
            var rng = SystemRandomNumberGenerator()
            guard game.reply(using: &rng) else {
                self.app.show("Bilge'nin kelimesi kalmadı, zinciri sen kazandın!", .success)
                self.finish()
                return
            }
            self.game = game
            self.startTimer()
        }
    }

    private func startTimer() {
        guard isTimed, let game else { return }
        timer.start(game.timeLimit) { [weak self] in self?.finish() }
    }
}
