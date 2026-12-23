import BilgeCore
import SwiftUI

/// Söz Savaşı: sefer haritasından durak seçilir, vuruşlar sırayla canlandırılır.
@MainActor
final class BattleViewModel: ObservableObject {
    struct Blow: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let onFoe: Bool
        let isBig: Bool
    }

    @Published private(set) var game: BattleGame?
    @Published private(set) var selection: [Int] = []
    @Published private(set) var reward: RewardSummary?
    /// Çubuklarda görünen canlar; darbe ekrana inince düşer.
    @Published private(set) var shownHealth = BattleGame.maxHealth
    @Published private(set) var shownFoeHealth = 0
    @Published private(set) var isBusy = false
    @Published private(set) var isFoeHit = false
    @Published private(set) var heroSwings = 0
    @Published private(set) var foeStrikes = 0
    @Published private(set) var shakes = 0
    @Published private(set) var blow: Blow?
    @Published private(set) var message = ""
    /// Bilgelik Vuruşu'nun sorusu ve verilen yanıt.
    @Published private(set) var question: QuizQuestion?
    @Published private(set) var chosen: String?

    private let app: AppModel
    /// Canlandırma hızı; testlerde sıfırdır.
    private let pace: Double
    private var rng = SystemRandomNumberGenerator()

    init(app: AppModel, pace: Double = 1) {
        self.app = app
        self.pace = pace
    }

    var nextStage: Int { app.progress.campaign + 1 }
    var hasProgress: Bool { reward == nil && !(game?.words.isEmpty ?? true) }
    var tiles: [BattleGame.Tile] { game?.tiles ?? [] }
    var power: Int { game.map { $0.word(selection).count >= 3 ? BattleGame.damage(of: $0.word(selection)) : 0 } ?? 0 }

    func start(_ number: Int) {
        guard let bank = app.bank, number <= nextStage else { return }
        let stage = Campaign.stage(number)
        let game = BattleGame(stage: stage, bank: bank, using: &rng)
        reward = nil
        question = nil
        selection = []
        isBusy = false
        self.game = game
        shownHealth = game.health
        shownFoeHealth = game.foeHealth
        message = "\(stage.foe.name): \(stage.foe.threat.lowercased(with: Turkish.locale))."
        app.feedback.play(.tap)
    }

    /// Sonuç ekranından: kazanıldıysa sıradaki durak, değilse aynısı.
    func continueCampaign() { start(game?.isWon == true ? (game?.stage.number ?? 0) + 1 : game?.stage.number ?? nextStage) }

    func tap(_ id: Int) {
        guard !isBusy, let tile = tiles.first(where: { $0.id == id }), tile.locked == 0 else { return }
        if let i = selection.firstIndex(of: id) { selection.removeSubrange(i...) } else { selection.append(id) }
        app.feedback.play(.tap)
    }

    func clear() { selection = [] }

    func attack() {
        guard !isBusy, var game else { return }
        do {
            let turn = try game.attack(with: selection, using: &rng)
            selection = []
            play(turn, after: game)
        } catch {
            shakes += 1
            selection = []
            app.feedback.play(.wrong)
            app.show(error.localizedDescription)
        }
    }

    func reshuffle() {
        guard !isBusy, var game else { return }
        selection = []
        let turn = game.reshuffle(using: &rng)
        play(turn, after: game)
    }

    func hint() {
        guard !isBusy, var game else { return }
        guard let path = game.suggestion() else { app.show("Bu harflerle kolay kelime kalmadı. Harfleri yenile."); return }
        guard app.spend(HintCost.battleWord) else { return }
        self.game = game
        selection = path
        app.feedback.play(.bonus)
    }

    // MARK: Bilgelik Vuruşu

    func askQuestion() {
        guard !isBusy, let game, game.canStrike, let bank = app.bank else { return }
        let level: Difficulty = game.stage.number <= 7 ? .easy : game.stage.number <= 14 ? .medium : .hard
        chosen = nil
        question = QuizGenerator(bank: bank).single(level: level, using: &rng)
        app.feedback.play(.bonus)
    }

    func answer(_ option: String) {
        guard let question, chosen == nil else { return }
        chosen = option
        app.note(question, isCorrect: option == question.answer)
        app.feedback.play(option == question.answer ? .correct : .wrong)
    }

    func strike() {
        guard var game, let question, let chosen else { return }
        let isCorrect = chosen == question.answer
        self.question = nil
        let damage = game.strike(isCorrect: isCorrect)
        play(BattleGame.Turn(word: isCorrect ? "Bilgelik Vuruşu" : "", damage: damage), after: game)
    }

    // MARK: Canlandırma

    private func play(_ turn: BattleGame.Turn, after game: BattleGame) {
        isBusy = true
        let number = game.stage.number
        Task {
            if turn.damage > 0 {
                heroSwings += 1
                await pause(0.26)
                blow = Blow(text: "\(turn.damage)", onFoe: true, isBig: turn.damage >= 30)
                isFoeHit = true
                shownFoeHealth = game.foeHealth
                message = turn.word.isEmpty ? "Zayıf bir vuruş: \(turn.damage) hasar" : "\(Turkish.upper(turn.word)): \(turn.damage) hasar"
                app.feedback.play(.correct)
                await pause(0.5)
                isFoeHit = false
            }
            self.game = game
            shownHealth = max(shownHealth, game.health) // şifa hemen görünür
            if turn.counter > 0 {
                await pause(0.25)
                foeStrikes += 1
                await pause(0.18)
                shownHealth = game.health
                blow = Blow(text: "\(turn.counter + turn.burn)", onFoe: false, isBig: false)
                message = line(for: turn, foe: game.stage.foe)
                app.feedback.play(.wrong)
                await pause(0.4)
            }
            guard self.game?.stage.number == number else { return }
            isBusy = false
            if game.isOver, reward == nil { reward = app.finish(game.result) }
        }
    }

    private func line(for turn: BattleGame.Turn, foe: Foe) -> String {
        if turn.burn > 0 { return "Yanan harfler \(turn.burn) can götürdü!" }
        switch turn.trick {
        case .lock: return "\(foe.name) harflerini kilitledi!"
        case .fog: return "\(foe.name) harfleri sise boğdu!"
        case .burn: return "\(foe.name) harfleri tutuşturdu. Yanmadan kullan!"
        default: return "\(foe.name) karşılık verdi: \(turn.counter) hasar"
        }
    }

    private func pause(_ seconds: Double) async {
        guard pace > 0 else { return }
        try? await Task.sleep(nanoseconds: UInt64(seconds * pace * 1_000_000_000))
    }
}
