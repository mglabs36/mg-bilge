import BilgeCore
import SwiftUI

@MainActor
final class WheelViewModel: ObservableObject {
    @Published private(set) var game: WheelGame?
    /// Seçili harflerin çemberdeki yerleri, seçiliş sırasıyla.
    @Published private(set) var selection: [Int] = []
    @Published private(set) var order: [Int] = []
    @Published private(set) var reward: RewardSummary?
    @Published private(set) var shakes = 0

    private let app: AppModel

    init(app: AppModel) {
        self.app = app
        start()
    }

    var letters: [Character] { game?.puzzle.letters ?? [] }
    var word: String { String(selection.map { letters[$0] }) }
    var hasProgress: Bool { reward == nil && !(game?.found.isEmpty ?? true) }

    func start() {
        reward = nil
        selection = []
        game = app.bank.flatMap { WheelGenerator(bank: $0).puzzle(level: app.progress.wheelLevel) }.map(WheelGame.init)
        order = Array(letters.indices)
    }

    /// Harfi kelimeye ekler; bir önceki harfe dönülürse son harfi geri alır.
    func extend(to index: Int) {
        guard letters.indices.contains(index) else { return }
        if selection.count > 1, selection[selection.count - 2] == index { selection.removeLast(); return }
        guard !selection.contains(index) else { return }
        selection.append(index)
        app.feedback.play(.tap)
    }

    /// Tek dokunuş: harfi ekler, son harfe yeniden dokunulursa çıkarır.
    func tap(_ index: Int) {
        if selection.last == index { selection.removeLast() } else { extend(to: index) }
    }

    func clear() { selection = [] }

    func submit() {
        guard var game, !selection.isEmpty else { return }
        let outcome = game.submit(word)
        selection = []
        self.game = game
        switch outcome {
        case .found: app.feedback.play(.correct)
        case .bonus:
            app.feedback.play(.bonus)
            app.show("Bonus kelime! +2 tüy", .success)
        case .alreadyFound: reject("Bunu zaten buldun.")
        case .tooShort: reject("En az üç harf birleştir.")
        case .unknown: reject("Bu kelime sözlükte yok.")
        }
        finishIfNeeded()
    }

    func shuffle() {
        selection = []
        order.shuffle()
        app.feedback.play(.tap)
    }

    func hint() {
        guard var game, !game.isComplete, app.spend(HintCost.revealLetter) else { return }
        game.revealLetter()
        self.game = game
        app.feedback.play(.bonus)
        finishIfNeeded()
    }

    private func reject(_ message: String) {
        shakes += 1
        app.feedback.play(.wrong)
        app.show(message)
    }

    private func finishIfNeeded() {
        guard let game, game.isComplete, reward == nil else { return }
        reward = app.finish(game.result)
    }
}
