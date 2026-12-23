import XCTest
@testable import BilgeCore

final class AdventureTests: XCTestCase {
    private let bank = Fixture.bank
    private let day = Fixture.day("2026-12-23")

    // MARK: Söz Savaşı

    /// Orta düzey bir oyuncu gibi davranan bot: eldeki kelimelerden rastgele birini yazar, soruların yarısını bilir.
    private func botWins(stage: Int, seed: UInt64) throws -> Bool {
        var rng = SeededGenerator(seed: seed)
        var game = BattleGame(stage: Campaign.stage(stage), bank: bank, using: &rng)
        var turns = 0
        while !game.isOver {
            turns += 1
            XCTAssertLessThan(turns, 100)
            if game.canStrike { _ = game.strike(isCorrect: Bool.random(using: &rng)); continue }
            let letters = String(game.tiles.filter { $0.locked == 0 }.map(\.letter))
            let least = game.stage.foe.tricks.contains(.armor) ? 4 : 3
            let options = bank.entries(formableFrom: letters).filter { $0.level == .easy && $0.text.count >= least && $0.text.count <= 5 && !game.words.contains($0.text) }
            guard let word = options.randomElement(using: &rng)?.text else { _ = game.reshuffle(using: &rng); continue }
            var left = game.tiles.filter { $0.locked == 0 }
            let ids = try word.map { letter in left.remove(at: try XCTUnwrap(left.firstIndex { $0.letter == letter })).id }
            let before = game.foeHealth
            let turn = try game.attack(with: ids, using: &rng)
            XCTAssertEqual(turn.word, word)
            XCTAssertLessThan(game.foeHealth, before)
            XCTAssertEqual(game.tiles.count, BattleGame.tileCount)
        }
        return game.isWon
    }

    func testCampaignGetsHarderButStaysWinnable() throws {
        func rate(_ stage: Int) throws -> Double {
            let wins = try (0..<30).filter { try botWins(stage: stage, seed: UInt64($0 * 97 + stage)) }.count
            return Double(wins) / 30
        }
        let first = try rate(1), middle = try rate(10), last = try rate(20)
        print("SEFER kazanma oranı:", first, middle, last)
        XCTAssertGreaterThan(first, 0.95)
        XCTAssertGreaterThan(middle, 0.4)
        XCTAssertGreaterThan(last, 0.05)
        XCTAssertLessThan(last, first)
    }

    func testCampaignStages() {
        XCTAssertEqual(Campaign.stage(1).foe.id, "hirsiz")
        XCTAssertTrue(Campaign.stage(20).isBoss)
        XCTAssertEqual(Campaign.stage(20).foe.id, "han")
        XCTAssertEqual(Campaign.stage(21).foe.id, "hirsiz")
        XCTAssertGreaterThan(Campaign.stage(21).health, Campaign.stage(1).health)
        XCTAssertEqual(Campaign.stage(0).number, 1)
    }

    func testBattleRefusals() {
        var rng = SeededGenerator(seed: 3)
        var game = BattleGame(stage: Campaign.stage(9), bank: bank, using: &rng)
        XCTAssertThrowsError(try game.attack(with: [0], using: &rng)) { XCTAssertEqual($0 as? BattleGame.Refusal, .tooShort) }
        XCTAssertEqual(game.health, 100, "Geçersiz hamle tur sayılmamalı")
        XCTAssertEqual(game.strike(isCorrect: true), 0, "Gösterge dolmadan vuruş yok")
        XCTAssertGreaterThan(BattleGame.damage(of: "kelime"), BattleGame.damage(of: "kel"))
        let ids = game.suggestion()
        XCTAssertNotNil(ids)
        XCTAssertTrue(bank.isWord(game.word(ids!)))
        XCTAssertGreaterThanOrEqual(ids!.count, 4, "Taş Dev'e kısa kelime önerilmemeli")
    }

    // MARK: Kelime Avı

    func testSearchBoardsContainAllWords() throws {
        for seed in 0..<30 {
            var rng = SeededGenerator(seed: UInt64(seed))
            var game = try XCTUnwrap(SearchGame(bank: bank, level: Difficulty.allCases[seed % 3], using: &rng))
            XCTAssertEqual(game.words.count, SearchGame.wordCount)
            XCTAssertNil(game.select(from: .init(0, 0), to: .init(0, 0)))
            let probe = game
            for word in probe.words {
                // Gizlenen kelime tabloda gerçekten okunabilmeli.
                var hit = false
                for r in 0..<8 { for c in 0..<8 { for (dr, dc) in [(0, 1), (1, 0), (1, 1), (0, -1), (-1, 0), (-1, 1)] where !hit {
                    let end = SearchGame.Cell(r + dr * (word.count - 1), c + dc * (word.count - 1))
                    guard (0..<8).contains(end.row), (0..<8).contains(end.column) else { continue }
                    let text = String(SearchGame.line(from: .init(r, c), to: end).map { probe.grid[$0.row][$0.column] })
                    if text == word { hit = game.select(from: .init(r, c), to: end) == word }
                } } }
                XCTAssertTrue(hit, word)
            }
            XCTAssertTrue(game.isComplete)
            XCTAssertTrue(game.result.perfect)
            XCTAssertNil(game.reveal())
        }
        XCTAssertEqual(SearchGame.line(from: .init(0, 0), to: .init(1, 3)).count, 1)
    }

    // MARK: Şimşek Turu

    func testLightning() {
        var rng = SeededGenerator(seed: 8)
        var game = LightningGame(bank: bank, level: .easy, using: &rng)
        XCTAssertGreaterThanOrEqual(game.claims.count, 40)
        XCTAssertEqual(Set(game.claims.map(\.question.id)).count, game.claims.count)
        let truths = game.claims.filter(\.isTrue).count
        XCTAssertTrue((game.claims.count / 5...game.claims.count * 4 / 5).contains(truths))
        for _ in 0..<12 { XCTAssertTrue(game.answer(game.current!.isTrue)) }
        XCTAssertEqual(game.multiplier, 5)
        XCTAssertFalse(game.answer(!game.current!.isTrue))
        XCTAssertEqual(game.multiplier, 1)
        XCTAssertEqual(game.missed.count, 1)
        XCTAssertTrue(game.result.won)
    }

    // MARK: Defter

    func testNotebookSpacing() throws {
        var rng = SeededGenerator(seed: 2)
        let generator = QuizGenerator(bank: bank)
        let q = try XCTUnwrap(generator.single(level: .easy, using: &rng))
        var p = PlayerProgress()
        ProgressEngine.note(missed: [q], known: [], in: &p, day: day)
        XCTAssertTrue(p.notebook.due(on: day).isEmpty, "Aynı gün sorulmaz")
        let tomorrow = Fixture.day("2026-12-24")
        XCTAssertEqual(p.notebook.due(on: tomorrow).map(\.id), [q.id])
        let review = generator.review(p.notebook.due(on: tomorrow), using: &rng)
        XCTAssertEqual(review.first?.id, q.id)
        XCTAssertEqual(Set(review[0].options).count, 4)
        ProgressEngine.note(missed: [], known: review, in: &p, day: tomorrow)
        XCTAssertTrue(p.notebook.due(on: Fixture.day("2026-12-25")).isEmpty)
        XCTAssertEqual(p.notebook.due(on: Fixture.day("2026-12-26")).count, 1)
        ProgressEngine.note(missed: [q], known: [], in: &p, day: Fixture.day("2026-12-26"))
        XCTAssertEqual(p.notebook.cards[q.id]?.box, 0)
        for d in ["2027-01-10", "2027-02-10", "2027-03-10", "2027-04-10", "2027-05-10"] { ProgressEngine.note(missed: [], known: [q], in: &p, day: Fixture.day(d)) }
        XCTAssertEqual(p.notebook.learned, 1)
        XCTAssertTrue(p.notebook.due(on: Fixture.day("2028-01-01")).isEmpty)
    }

    func testPairOptionsShareWordClass() {
        let verb: (String) -> Bool = { $0.count > 4 && ($0.hasSuffix("mak") || $0.hasSuffix("mek")) }
        for seed in 0..<40 {
            var rng = SeededGenerator(seed: UInt64(seed))
            for q in QuizGenerator(bank: bank).questions(level: .easy, using: &rng) where q.kind == .synonym || q.kind == .antonym {
                XCTAssertTrue(Set(q.options.map(verb)).count == 1, "\(q.prompt): \(q.options)")
            }
        }
    }

    // MARK: Kayıt

    /// 1.0.15 ve öncesinin kaydı yeni alanlar yüzünden kaybolmamalı.
    func testOldSaveSurvivesUpgrade() throws {
        let old = #"{"xp":740,"feathers":212,"streak":3,"bestStreak":5,"lastPlayed":{"description":"2026-12-23"},"wheelLevel":9,"stats":{"rounds":20,"wins":15,"wordsFound":80,"bonusWords":4,"quizCorrect":40,"perfectRounds":2,"hintlessWins":9,"hiddenWins":3,"bestChain":6,"questsCompleted":4,"longestWord":"kelebek","roundsByMode":{"wheel":8},"bestScores":{"wheel":250}},"achievements":{"ilk-adim":{"description":"2026-12-23"}}}"#
        let p = try ProgressBackup.decode(Data(old.utf8))
        XCTAssertEqual(p.xp, 740)
        XCTAssertEqual(p.wheelLevel, 9)
        XCTAssertEqual(p.stats.longestWord, "kelebek")
        XCTAssertEqual(p.achievements.count, 1)
        XCTAssertEqual(p.campaign, 0)
        XCTAssertEqual(p.outfit, "bozkir")
        XCTAssertThrowsError(try ProgressBackup.decode(Data("{}".utf8)))
    }

    func testHalfFinishedWheelIsSaved() throws {
        var p = PlayerProgress()
        var game = WheelGame(puzzle: try XCTUnwrap(WheelGenerator(bank: bank).puzzle(level: 1)))
        _ = game.submit(game.puzzle.targets[0])
        p.wheelGame = game
        let copy = try ProgressBackup.decode(ProgressBackup.encode(p))
        XCTAssertEqual(copy, p)
        _ = ProgressEngine.apply(GameResult(mode: .wheel, score: 1, won: true), to: &p, day: day)
        XCTAssertNil(p.wheelGame)
    }

    func testOutfits() {
        var p = PlayerProgress()
        XCTAssertFalse(ProgressEngine.wear(Outfit.all[1], in: &p))
        p.feathers = 200
        XCTAssertTrue(ProgressEngine.wear(Outfit.all[1], in: &p))
        XCTAssertEqual(p.feathers, 80)
        XCTAssertTrue(ProgressEngine.wear(Outfit.all[0], in: &p))
        XCTAssertTrue(ProgressEngine.wear(Outfit.all[1], in: &p))
        XCTAssertEqual(p.feathers, 80, "İkinci kez ödenmemeli")
    }

    func testBattleProgress() {
        var p = PlayerProgress()
        _ = ProgressEngine.apply(GameResult(mode: .battle, score: 80, won: true, stage: 3), to: &p, day: day)
        _ = ProgressEngine.apply(GameResult(mode: .battle, score: 80, won: true, stage: 1), to: &p, day: day)
        XCTAssertEqual(p.campaign, 3)
        XCTAssertEqual(p.stats.battlesWon, 2)
    }

    func testSpelling() {
        XCTAssertEqual(Spelling.display("kağıt"), "kâğıt")
        XCTAssertEqual(Spelling.display("kalem"), "kalem")
    }

    func testSharedResultHidesTheWord() throws {
        var game = HiddenGame(answer: "kitap", isDaily: true)
        for guess in ["kalem", "kitap"] { try game.submit(guess, bank: Fixture.bank) }
        let text = game.shareText(day: DayKey(Date()))
        XCTAssertTrue(text.contains("2/6"))
        XCTAssertTrue(text.contains("🟩🟩🟩🟩🟩"))
        XCTAssertFalse(text.lowercased().contains("kitap"))
    }

    func testPairOptionsNeverGiveEachOtherAway() {
        var rng = SystemRandomNumberGenerator()
        let pairs = Fixture.bank.synonyms + Fixture.bank.antonyms
        for _ in 0..<12 {
            for q in QuizGenerator(bank: Fixture.bank).questions(level: .easy, using: &rng) where q.kind == .synonym || q.kind == .antonym {
                XCTAssertEqual(q.options.count, 4)
                XCTAssertFalse(pairs.contains { q.options.contains($0.a) && q.options.contains($0.b) }, "\(q.options)")
            }
        }
    }

    func testAddedWordIsAskedNextDay() throws {
        let day = DayKey(Date(timeIntervalSince1970: 1_798_000_000)), next = DayKey(Date(timeIntervalSince1970: 1_798_086_400))
        let meaning = Meaning(word: "kalem", category: .noun, level: .easy, text: "Yazı yazma aracı")
        var notebook = Notebook()
        notebook.add(meaning, day: day)
        XCTAssertTrue(notebook.contains(meaning))
        XCTAssertTrue(notebook.due(on: day).isEmpty)
        XCTAssertEqual(notebook.due(on: next).map(\.answer), ["kalem"])
    }
}
