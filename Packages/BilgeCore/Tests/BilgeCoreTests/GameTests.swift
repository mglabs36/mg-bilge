import XCTest
@testable import BilgeCore

final class GameTests: XCTestCase {
    private let bank = Fixture.bank

    // MARK: Harf Çemberi

    func testWheelPuzzlesAreSolvableAndStable() throws {
        let generator = WheelGenerator(bank: bank)
        var bases = Set<String>()
        for level in Array(1...60) + [150, 999] {
            let puzzle = try XCTUnwrap(generator.puzzle(level: level), "bölüm \(level)")
            XCTAssertEqual(puzzle, generator.puzzle(level: level), "Aynı bölüm hep aynı olmalı")
            XCTAssertEqual(puzzle.letters.count, WheelGenerator.letterCount(level: level))
            XCTAssertEqual(puzzle.targets.count, WheelGenerator.targetCount(level: level))
            XCTAssertEqual(Set(puzzle.targets).count, puzzle.targets.count)
            let bag = try XCTUnwrap(LetterCounts(String(puzzle.letters)))
            for word in puzzle.targets + puzzle.bonus { XCTAssertTrue(bag.canForm(try XCTUnwrap(LetterCounts(word))), word) }
            XCTAssertTrue(puzzle.bonus.isDisjoint(with: puzzle.targets))
            bases.insert(puzzle.targets.last!)
        }
        XCTAssertGreaterThan(bases.count, 55, "Bölümler birbirini tekrarlamamalı")
    }

    func testWheelScoringAndHints() throws {
        var game = WheelGame(puzzle: WheelPuzzle(level: 1, letters: Array("kalem"), targets: ["kale", "kalem"], bonus: ["elma"]))
        XCTAssertEqual(game.submit("ke"), .tooShort)
        XCTAssertEqual(game.submit("mek"), .unknown)
        XCTAssertEqual(game.submit("ELMA"), .bonus)
        XCTAssertEqual(game.submit("elma"), .alreadyFound)
        XCTAssertEqual(game.submit("kale"), .found)
        XCTAssertFalse(game.isComplete)
        for _ in 0..<5 { XCTAssertEqual(game.revealLetter(), "kalem") }
        XCTAssertTrue(game.isComplete)
        XCTAssertNil(game.revealLetter())
        XCTAssertTrue(game.result.won)
        XCTAssertFalse(game.result.perfect)
        XCTAssertEqual(game.score, 40 + 50 + 20)
        XCTAssertEqual(game.result.longestWord, "kalem")
    }

    // MARK: Gizli Kelime

    func testRepeatedLettersAreMarkedOnce() {
        XCTAssertEqual(HiddenGame.marks(for: "kabak", answer: "bakla"), [.present, .correct, .present, .present, .absent])
        XCTAssertEqual(HiddenGame.marks(for: "kitap", answer: "kitap"), Array(repeating: .correct, count: 5))
        // "kalem" içinde birer e ve l var: yalnızca ilk e ve ilk l "başka yerde" sayılır.
        XCTAssertEqual(HiddenGame.marks(for: "elele", answer: "kalem"), [.present, .present, .absent, .absent, .absent])
    }

    func testHiddenGameFlow() throws {
        var game = HiddenGame(answer: "kitap", isDaily: true)
        XCTAssertThrowsError(try game.submit("ev", bank: bank)) { XCTAssertEqual($0 as? GuessError, .wrongLength) }
        XCTAssertThrowsError(try game.submit("ğğğğğ", bank: bank)) { XCTAssertEqual($0 as? GuessError, .unknownWord) }
        try game.submit("bahar", bank: bank)
        XCTAssertThrowsError(try game.submit("bahar", bank: bank)) { XCTAssertEqual($0 as? GuessError, .repeated) }
        XCTAssertEqual(game.keyboard["a"], .correct)
        XCTAssertEqual(game.keyboard["b"], .absent)
        XCTAssertEqual(game.revealPosition(), 0)
        try game.submit("KİTAP", bank: bank)
        XCTAssertTrue(game.isWon)
        XCTAssertThrowsError(try game.submit("deniz", bank: bank)) { XCTAssertEqual($0 as? GuessError, .finished) }
        XCTAssertFalse(game.result.perfect, "İpucu alınan oyun kusursuz sayılmaz")
        let copy = try JSONDecoder().decode(HiddenGame.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(copy, game)
    }

    func testDailyWordIsSameAllDayAndChanges() {
        let generator = HiddenGenerator(bank: bank)
        let a = generator.daily(Fixture.day("2026-12-23")), b = generator.daily(Fixture.day("2026-12-23"))
        XCTAssertNotNil(a)
        XCTAssertEqual(a, b)
        let extra = ContentPack(id: "ek", title: "Ek", words: [.init(category: .noun, level: .easy, words: "zzzzz yyyyy")])
        let extended = HiddenGenerator(bank: WordBank(packs: [Fixture.pack, extra]))
        XCTAssertEqual(extended.daily(Fixture.day("2026-12-23")), a, "Ek paket günün kelimesini değiştirmemeli")
        let week = Set((10...19).compactMap { generator.daily(Fixture.day("2026-12-\($0)"))?.answer })
        XCTAssertGreaterThan(week.count, 7)
    }

    // MARK: Bilgi Turu

    func testQuizQuestionsAreWellFormed() {
        let generator = QuizGenerator(bank: bank)
        for seed in 0..<40 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let questions = generator.questions(level: Difficulty.allCases[seed % 3], using: &rng)
            XCTAssertEqual(questions.count, QuizGenerator.questionCount)
            for q in questions {
                XCTAssertEqual(Set(q.options).count, 4, q.prompt)
                XCTAssertTrue(q.options.contains(q.answer))
                XCTAssertFalse(q.options.contains(q.prompt))
                if q.kind == .synonym || q.kind == .antonym {
                    let source = q.kind == .synonym ? bank.synonyms : bank.antonyms
                    let valid = source.filter { $0.contains(q.prompt) }.flatMap { [$0.a, $0.b] }
                    XCTAssertEqual(q.options.filter(valid.contains), [q.answer], "Birden çok doğru şık: \(q.prompt)")
                }
            }
        }
    }

    func testEveryPublishedTopicFillsARoundFromItself() throws {
        let manifest = try JSONDecoder().decode(ContentManifest.self, from: Data(contentsOf: Fixture.contentURL.appendingPathComponent("manifest.json")))
        let packs = try manifest.packs.map { try ContentPack.decode(Data(contentsOf: Fixture.contentURL.appendingPathComponent($0.file))) }
        let generator = QuizGenerator(bank: WordBank(packs: [Fixture.pack] + packs))
        for (i, topic) in packs.enumerated() {
            var rng = SeededGenerator(seed: UInt64(i))
            let questions = generator.questions(level: .medium, topic: topic, using: &rng)
            XCTAssertEqual(questions.count, QuizGenerator.questionCount, topic.id)
            let own = Set(topic.meanings.map(\.word) + topic.idioms.map(\.meaning) + (topic.synonyms + topic.antonyms).map(\.b))
            for q in questions {
                XCTAssertTrue(own.contains(q.answer), "\(topic.id): \(q.prompt)")
                XCTAssertEqual(Set(q.options).count, 4)
            }
        }
    }

    func testQuizScoringStreakAndHint() {
        let q = QuizQuestion(kind: .meaning, prompt: "?", options: ["a", "b", "c", "d"], answer: "c", explanation: "")
        var game = QuizGame(questions: [q, q, q])
        XCTAssertTrue(game.answer("c", timeLeft: 1))
        XCTAssertFalse(game.answer("c"), "Aynı soru iki kez yanıtlanamaz")
        XCTAssertEqual(game.score, 15)
        game.next()
        game.removeTwoOptions()
        XCTAssertEqual(game.removed.count, 2)
        XCTAssertFalse(game.removed.contains("c"))
        XCTAssertFalse(game.answer(nil))
        XCTAssertEqual(game.streak, 0)
        game.next()
        game.next()
        XCTAssertEqual(game.index, 2, "Yanıtlanmadan geçilemez")
        game.answer("c")
        game.next()
        XCTAssertTrue(game.isOver)
        XCTAssertNil(game.current)
        XCTAssertTrue(game.result.won)
        XCTAssertFalse(game.result.perfect)
    }

    // MARK: Kelime Zinciri

    func testChainRules() throws {
        XCTAssertEqual(ChainGame.nextLetter(after: "dağ"), "a")
        XCTAssertEqual(ChainGame.nextLetter(after: "kalem"), "m")
        var rng = SeededGenerator(seed: 5)
        var game = ChainGame(bank: bank, level: .easy, using: &rng)
        let letter = try XCTUnwrap(game.requiredLetter)
        let wrong = try XCTUnwrap(bank.entries.first { $0.text.first != letter }).text
        XCTAssertThrowsError(try game.play(wrong)) { XCTAssertEqual($0 as? ChainError, .wrongLetter(letter)) }
        XCTAssertThrowsError(try game.play("a")) { XCTAssertEqual($0 as? ChainError, .tooShort) }
        XCTAssertThrowsError(try game.play(String(letter) + "zzzz")) { XCTAssertEqual($0 as? ChainError, .unknown) }
        for _ in 0..<12 {
            let word = try XCTUnwrap(game.suggestion(using: &rng))
            try game.play(word)
            XCTAssertThrowsError(try game.play(word))
            XCTAssertTrue(game.reply(using: &rng))
            XCTAssertGreaterThan(bank.words(startingWith: try XCTUnwrap(game.requiredLetter)).count, 30, "Bilge oyuncuyu sıkıştırmamalı")
        }
        XCTAssertEqual(game.playerWords, 12)
        XCTAssertEqual(Set(game.links.map(\.word)).count, game.links.count)
        XCTAssertGreaterThan(game.score, 0)
        XCTAssertGreaterThanOrEqual(game.timeLimit, 9)
    }

    // MARK: Eşleştirme

    func testMatchPairsAreUnambiguous() {
        let everything = bank.synonyms + bank.antonyms
        for seed in 0..<40 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let game = MatchGame(relation: seed % 2 == 0 ? .synonym : .antonym, bank: bank, using: &rng)
            XCTAssertEqual(game.pairs.count, MatchGame.pairCount)
            XCTAssertEqual(Set(game.left + game.right).count, MatchGame.pairCount * 2)
            for l in game.left {
                for r in game.right where !game.pairs.contains(WordPair(l, r)) {
                    XCTAssertFalse(everything.contains { $0.contains(l) && $0.contains(r) }, "\(l)-\(r)")
                }
            }
        }
    }

    func testMatchScoring() {
        var rng = SeededGenerator(seed: 1)
        var game = MatchGame(relation: .synonym, bank: bank, using: &rng)
        XCTAssertFalse(game.tryMatch(left: game.pairs[0].a, right: game.pairs[1].b))
        XCTAssertEqual(game.score, 0)
        for pair in game.pairs.dropLast() { XCTAssertTrue(game.tryMatch(left: pair.a, right: pair.b)) }
        XCTAssertNotNil(game.revealPair())
        XCTAssertTrue(game.isComplete)
        XCTAssertNil(game.revealPair())
        XCTAssertEqual(game.score, 6 * 12 - 4)
    }

    func testEmptyBankNeverCrashes() {
        let empty = WordBank(packs: [])
        var rng = SeededGenerator(seed: 0)
        XCTAssertNil(WheelGenerator(bank: empty).puzzle(level: 1))
        XCTAssertNil(HiddenGenerator(bank: empty).daily(Fixture.day("2026-01-01")))
        XCTAssertTrue(QuizGenerator(bank: empty).questions(level: .easy, using: &rng).isEmpty)
        var chain = ChainGame(bank: empty, level: .easy, using: &rng)
        XCTAssertFalse(chain.reply(using: &rng))
        XCTAssertNil(chain.suggestion(using: &rng))
        XCTAssertTrue(MatchGame(relation: .synonym, bank: empty, using: &rng).pairs.isEmpty)
    }
}
