import XCTest
@testable import BilgeCore

final class ProgressTests: XCTestCase {
    private let day1 = Fixture.day("2026-12-30"), day2 = Fixture.day("2026-12-31"), day3 = Fixture.day("2027-01-01")
    private let win = GameResult(mode: .quiz, score: 120, won: true, correctAnswers: 8)

    func testLevelCurve() {
        XCTAssertEqual(LevelInfo(xp: 0).number, 1)
        XCTAssertEqual(LevelInfo(xp: 99).number, 1)
        XCTAssertEqual(LevelInfo(xp: 100).number, 2)
        XCTAssertEqual(LevelInfo(xp: 240).number, 3)
        XCTAssertEqual(LevelInfo(xp: -5).number, 1)
        XCTAssertEqual(LevelInfo(xp: 1_000_000).title, "Bilge")
    }

    func testWorldSaveSurvivesAndOldBackupsStillOpen() throws {
        var p = PlayerProgress()
        p.world = #"{"tas":42,"soz":["akıl"]}"#
        XCTAssertEqual(try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(p)), p)
        XCTAssertNil(try JSONDecoder().decode(PlayerProgress.self, from: Data(#"{"xp":10}"#.utf8)).world)
    }

    func testStreakContinuesAcrossYearAndBreaks() {
        var p = PlayerProgress()
        _ = ProgressEngine.apply(win, to: &p, day: day1)
        _ = ProgressEngine.apply(win, to: &p, day: day1)
        XCTAssertEqual(p.streak, 1)
        _ = ProgressEngine.apply(win, to: &p, day: day2)
        _ = ProgressEngine.apply(win, to: &p, day: day3)
        XCTAssertEqual(p.streak, 3)
        let later = Fixture.day("2027-01-05")
        XCTAssertEqual(p.currentStreak(on: later), 0)
        _ = ProgressEngine.apply(win, to: &p, day: later)
        XCTAssertEqual(p.streak, 1)
        XCTAssertEqual(p.bestStreak, 3)
    }

    func testRewardsLevelUpAndAchievementsOnce() {
        var p = PlayerProgress()
        let first = ProgressEngine.apply(win, to: &p, day: day1)
        XCTAssertTrue(first.leveledUp)
        XCTAssertTrue(first.newAchievements.contains("ilk-adim"))
        XCTAssertEqual(p.feathers, 60 + first.feathers)
        let second = ProgressEngine.apply(win, to: &p, day: day1)
        XCTAssertFalse(second.newAchievements.contains("ilk-adim"))
        XCTAssertFalse(first.isBestScore, "İlk tur rekor sayılmaz")
        var better = win; better.score = 500
        XCTAssertTrue(ProgressEngine.apply(better, to: &p, day: day1).isBestScore)
    }

    func testWheelLevelAdvancesOnlyOnWin() {
        var p = PlayerProgress()
        _ = ProgressEngine.apply(GameResult(mode: .wheel, score: 10, won: false), to: &p, day: day1)
        XCTAssertEqual(p.wheelLevel, 1)
        _ = ProgressEngine.apply(GameResult(mode: .wheel, score: 10, won: true), to: &p, day: day1)
        XCTAssertEqual(p.wheelLevel, 2)
    }

    func testDailyQuestsAreStableAndCapped() {
        XCTAssertEqual(DailyQuests(day: day1), DailyQuests(day: day1))
        XCTAssertEqual(Set(DailyQuests(day: day1).quests.map(\.id)).count, 3)
        for goal in Quest.Goal.allCases {
            var quest = Quest(goal: goal, target: 2, reward: 1)
            let strong = [GameMode.wheel, .hidden, .chain, .battle, .search].map {
                GameResult(mode: $0, score: 1, won: true, wordsFound: 9, correctAnswers: 9, bonusWords: 9, longestWord: "kelimeler")
            }
            for _ in 0..<2 { strong.forEach { quest.apply($0) } }
            XCTAssertTrue(quest.isDone, "\(goal)")
            XCTAssertEqual(quest.progress, 2)
        }
    }

    func testQuestRewardIsPaidOnce() {
        var p = PlayerProgress()
        let big = GameResult(mode: .wheel, score: 0, won: true, wordsFound: 50, correctAnswers: 50, bonusWords: 5, longestWord: "kelimeler")
        var completed = 0
        for _ in 0..<6 { completed += ProgressEngine.apply(big, to: &p, day: day1).completedQuests.count }
        XCTAssertLessThanOrEqual(completed, 3)
        XCTAssertEqual(p.stats.questsCompleted, completed)
        ProgressEngine.refresh(&p, day: day2)
        XCTAssertEqual(p.quests?.day, day2)
        XCTAssertTrue(p.quests!.quests.allSatisfy { $0.progress == 0 })
    }

    func testSpending() {
        var p = PlayerProgress()
        XCTAssertTrue(ProgressEngine.spend(60, from: &p))
        XCTAssertFalse(ProgressEngine.spend(1, from: &p))
        XCTAssertEqual(p.feathers, 0)
    }

    func testStoreRoundTripAndRecoversFromCorruption() throws {
        let dir = Fixture.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = ProgressStore(directory: dir)
        XCTAssertEqual(store.load(), PlayerProgress())
        var p = PlayerProgress()
        _ = ProgressEngine.apply(win, to: &p, day: day1)
        try store.save(p)
        let first = p
        _ = ProgressEngine.apply(win, to: &p, day: day2)
        try store.save(p)
        XCTAssertEqual(store.load(), p)
        try Data("bozuk".utf8).write(to: dir.appendingPathComponent("ilerleme.json"))
        XCTAssertEqual(store.load(), first, "Bozuk dosyada yedeğe dönmeli")
        try store.save(p)
        XCTAssertEqual(store.load(), p)
        try store.reset()
        XCTAssertEqual(store.load(), PlayerProgress())
    }
}
