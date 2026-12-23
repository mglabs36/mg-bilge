import BilgeCore
import CryptoKit
import XCTest
@testable import Bilge

@MainActor
private final class SilentFeedback: FeedbackPlaying {
    var soundEnabled = true
    var hapticsEnabled = true
    private(set) var events: [FeedbackEvent] = []
    func play(_ event: FeedbackEvent) { events.append(event) }
}

/// Bellekteki dosyaları veren ağ; indirme akışını gerçek sunucu olmadan sınar.
private final class StubFetcher: ContentFetching, @unchecked Sendable {
    var files: [String: Data] = [:]
    func fetch(_ url: URL, limit: Int, progress: @escaping @Sendable (Int) -> Void) async throws -> Data {
        guard let data = files[url.lastPathComponent] else { throw UpdateError.offline }
        progress(data.count)
        return data
    }
}

@MainActor
final class ViewModelTests: XCTestCase {
    private var directory: URL!
    private var feedback: SilentFeedback!
    private var fetcher: StubFetcher!
    private var suite: String!
    private var date = Date(timeIntervalSince1970: 1_798_000_000)

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("vm-" + UUID().uuidString)
        feedback = SilentFeedback()
        fetcher = StubFetcher()
        suite = "test-" + UUID().uuidString
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        UserDefaults().removePersistentDomain(forName: suite)
    }

    private func makeApp(base: URL? = nil) async throws -> AppModel {
        let resource = try XCTUnwrap(Bundle.main.url(forResource: "temel", withExtension: "json"))
        let content = ContentStore(base: base ?? resource, directory: directory.appendingPathComponent("paketler"))
        let updates = UpdateService(manifestURL: URL(string: "https://ornek.test/manifest.json")!, fetcher: fetcher, store: content, appVersion: "1.0.0")
        let environment = AppEnvironment(progressStore: ProgressStore(directory: directory), contentStore: content, updates: updates,
                                         releases: ReleaseService(site: URL(string: "https://ornek.test")!, fetcher: fetcher),
                                         feedback: feedback, defaults: UserDefaults(suiteName: suite)!)
        let app = AppModel(environment: environment, now: { [unowned self] in self.date })
        await app.loadContent()
        return app
    }

    private func wait(_ what: String, until condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(nanoseconds: 20_000_000) }
        XCTAssertTrue(condition(), what)
    }

    func testMissingContentShowsFailureInsteadOfCrashing() async throws {
        let app = try await makeApp(base: directory.appendingPathComponent("yok.json"))
        guard case .failed(let message) = app.phase else { return XCTFail("Hata bekleniyordu") }
        XCTAssertFalse(message.isEmpty)
        XCTAssertNil(WheelViewModel(app: app).game)
        XCTAssertNil(HiddenViewModel(app: app).game)
    }

    func testWheelCompletesLevelAndSaves() async throws {
        let app = try await makeApp()
        let model = WheelViewModel(app: app)
        let puzzle = try XCTUnwrap(model.game?.puzzle)
        for word in puzzle.targets {
            var left = Array(puzzle.letters.enumerated())
            for letter in word {
                let i = try XCTUnwrap(left.firstIndex { $0.element == letter })
                model.extend(to: left.remove(at: i).offset)
            }
            XCTAssertEqual(model.word, word)
            model.submit()
        }
        XCTAssertNotNil(model.reward)
        XCTAssertEqual(app.progress.wheelLevel, 2)
        XCTAssertEqual(ProgressStore(directory: directory).load(), app.progress, "İlerleme diske yazılmalı")
        model.start()
        XCTAssertEqual(model.game?.puzzle.level, 2)
        XCTAssertNil(model.reward)
    }

    func testWheelSelectionUndo() async throws {
        let model = WheelViewModel(app: try await makeApp())
        model.extend(to: 0); model.extend(to: 1); model.extend(to: 2); model.extend(to: 1)
        XCTAssertEqual(model.selection, [0, 1], "Geri dönünce son harf bırakılmalı")
        model.tap(1)
        XCTAssertEqual(model.selection, [0])
        model.extend(to: 99)
        XCTAssertEqual(model.selection, [0])
    }

    func testHintsCostFeathersAndStopWhenEmpty() async throws {
        let app = try await makeApp()
        let model = WheelViewModel(app: app)
        let before = app.progress.feathers
        model.hint()
        XCTAssertEqual(app.progress.feathers, before - HintCost.revealLetter)
        for _ in 0..<20 { _ = app.spend(5) }
        XCTAssertGreaterThanOrEqual(app.progress.feathers, 0)
        XCTAssertFalse(app.spend(1_000))
        XCTAssertEqual(app.toast?.style, .error)
    }

    func testDailyWordSurvivesRestartAndRenewsNextDay() async throws {
        let app = try await makeApp()
        let model = HiddenViewModel(app: app)
        let answer = try XCTUnwrap(model.game?.answer)
        "kabak".forEach(model.type)
        model.type("z")
        XCTAssertEqual(model.typed, "kabak", "Altıncı harf yazılamamalı")
        model.deleteLast(); model.type("k")
        if answer != "kabak" {
            model.submit()
            let reopened = HiddenViewModel(app: try await makeApp())
            XCTAssertEqual(reopened.game?.guesses, ["kabak"])
        }
        answer.forEach(model.type)
        model.submit()
        XCTAssertNotNil(model.reward)
        XCTAssertEqual(app.dailyHidden?.isWon, true)
        XCTAssertEqual(HiddenViewModel(app: app).game?.isDaily, false, "Günlük bitince alıştırma açılmalı")
        date += 86_400
        app.refreshDay()
        XCTAssertNil(app.dailyHidden)
        XCTAssertEqual(HiddenViewModel(app: app).game?.isDaily, true)
    }

    func testQuizFullRound() async throws {
        let app = try await makeApp()
        app.settings.timed = false
        let model = QuizViewModel(app: app)
        model.start()
        while let question = model.game?.current {
            model.answer(question.answer)
            model.next()
        }
        XCTAssertNotNil(model.reward)
        XCTAssertEqual(app.progress.stats.quizCorrect, 10)
        XCTAssertEqual(app.progress.stats.perfectRounds, 1)
        XCTAssertFalse(model.timer.isRunning)
    }

    func testChainRound() async throws {
        let app = try await makeApp()
        let model = ChainViewModel(app: app)
        model.start()
        XCTAssertTrue(model.timer.isRunning)
        model.typed = "x"
        model.submit()
        XCTAssertEqual(model.shakes, 1)
        model.hint()
        XCTAssertFalse(model.typed.isEmpty)
        model.submit()
        XCTAssertEqual(model.game?.playerWords, 1)
        try await wait("Bilge yanıt vermeli") { model.game?.links.count == 3 }
        model.finish()
        model.finish()
        XCTAssertEqual(app.progress.stats.rounds, 1, "Tur iki kez sayılmamalı")
        XCTAssertFalse(model.timer.isRunning)
    }

    func testMatchRound() async throws {
        let app = try await makeApp()
        let model = MatchViewModel(app: app)
        model.start()
        let pairs = try XCTUnwrap(model.game?.pairs)
        model.chooseRight(pairs[0].b)
        XCTAssertEqual(model.game?.mistakes, 0, "Soldan seçilmeden hata sayılmamalı")
        for pair in pairs { model.chooseLeft(pair.a); model.chooseRight(pair.b) }
        XCTAssertNotNil(model.reward)
        XCTAssertEqual(app.progress.stats.perfectRounds, 1)
    }

    func testTimerExpires() async throws {
        let timer = RoundTimer()
        var expired = 0
        timer.start(0.2) { expired += 1 }
        try await wait("Süre dolmalı") { expired == 1 }
        timer.isPaused = true
        timer.start(0.2) { expired += 1 }
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(expired, 1, "Duraklatılmış süre ilerlememeli")
        timer.stop()
    }

    func testUpdateInstallsNewWordsIntoRunningGame() async throws {
        let app = try await makeApp()
        let model = UpdateViewModel(app: app)
        model.check()
        try await wait("Çevrimdışı hatası") { model.phase == .failed(UpdateError.offline.localizedDescription) }

        let pack = ContentPack(id: "ek", title: "Ek", words: [.init(category: .noun, level: .hard, words: "zümrütüanka")])
        let data = try JSONEncoder().encode(pack)
        let info = PackInfo(id: "ek", version: 1, title: "Ek", summary: "", file: "ek.json", bytes: data.count, sha256: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
        fetcher.files = ["manifest.json": try JSONEncoder().encode(ContentManifest(schema: 1, packs: [info])), "ek.json": data]
        XCTAssertEqual(app.bank?.isWord("zümrütüanka"), false)
        model.check()
        try await wait("Paket bulunmalı") { model.available == [info] }
        model.install([info])
        try await wait("Paket kurulmalı") { !model.isBusy && app.installed.map(\.id) == ["ek"] }
        XCTAssertEqual(app.bank?.isWord("zümrütüanka"), true)
        XCTAssertTrue(model.available.isEmpty)
        model.check()
        try await wait("Güncel olmalı") { model.phase == .ready }
        XCTAssertTrue(model.available.isEmpty)
    }

    func testReleaseIsAnnouncedOnlyWhenNewer() async throws {
        let app = try await makeApp()
        fetcher.files["surum.json"] = Data(#"{"version":"0.0.1","notes":[]}"#.utf8)
        await app.checkReleaseQuietly()
        XCTAssertNil(app.newRelease)
        fetcher.files["surum.json"] = Data(#"{"version":"99.0.0","notes":["Yeni"]}"#.utf8)
        await app.checkReleaseQuietly()
        XCTAssertNil(app.newRelease, "Üç saat dolmadan yeniden bakılmamalı")
        date += 11_000
        await app.checkReleaseQuietly()
        XCTAssertEqual(app.newRelease?.version, "99.0.0")
    }

    func testQuizUsesOnlyChosenTopic() async throws {
        let app = try await makeApp()
        let words = (0..<12).map { i in Meaning(word: "kelime\(i)", category: .noun, level: .easy, text: "anlam \(i)") }
        let pack = ContentPack(id: "ek", title: "Ek Konu", meanings: words)
        let store = ContentStore(base: Bundle.main.url(forResource: "temel", withExtension: "json")!, directory: directory.appendingPathComponent("paketler"))
        let info = PackInfo(id: "ek", version: 1, title: "", summary: "", file: "", bytes: 0, sha256: "")
        _ = try store.install(try JSONEncoder().encode(pack), expecting: info)
        await app.loadContent()
        let model = QuizViewModel(app: app, topicID: "ek")
        XCTAssertEqual(model.topicTitle, "Ek Konu")
        model.start()
        XCTAssertEqual(model.game?.questions.count, 10)
        XCTAssertTrue(model.game!.questions.allSatisfy { $0.answer.hasPrefix("kelime") })
    }

    func testSettingsPersistAndDriveFeedback() async throws {
        let app = try await makeApp()
        app.settings.theme = .dark
        app.settings.sound = false
        XCTAssertFalse(feedback.soundEnabled)
        let again = try await makeApp()
        XCTAssertEqual(again.settings.theme, .dark)
        XCTAssertFalse(again.settings.sound)
        XCTAssertTrue(again.settings.haptics)
    }

    func testBundledAssetsExist() {
        for event in FeedbackEvent.allCases {
            XCTAssertNotNil(Bundle.main.url(forResource: event.rawValue, withExtension: "wav"), event.rawValue)
        }
        XCTAssertNotNil(UIImage(named: "BilgeIkon"))
        XCTAssertNotNil(Bundle.main.url(forResource: "bilge-ikon", withExtension: "svg"))
        for name in ["Zemin", "Yuzey", "Cizgi", "Murekkep", "Soluk", "Ana", "AnaUstu", "Dogru", "Kehribar", "KehribarUstu", "KehribarAlt", "Mercan"] {
            XCTAssertNotNil(UIColor(named: name), name)
        }
        for a in Achievement.all { XCTAssertNotNil(UIImage(systemName: a.symbol), a.symbol) }
        for m in GameMode.allCases { XCTAssertNotNil(UIImage(systemName: m.symbol), m.symbol) }
    }

    func testPublishedPackSymbolsExist() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("content/manifest.json")
        let manifest = try JSONDecoder().decode(ContentManifest.self, from: Data(contentsOf: url))
        for pack in manifest.packs { XCTAssertNotNil(UIImage(systemName: try XCTUnwrap(pack.symbol)), pack.id) }
    }
}
