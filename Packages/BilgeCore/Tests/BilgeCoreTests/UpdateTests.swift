import XCTest
@testable import BilgeCore

/// Bellekten yanıt veren sahte ağ.
private final class FakeFetcher: ContentFetching, @unchecked Sendable {
    var files: [String: Data] = [:]
    var error: Error?

    func fetch(_ url: URL, limit: Int, progress: @escaping @Sendable (Int) -> Void) async throws -> Data {
        if let error { throw error }
        guard let data = files[url.absoluteString] else { throw UpdateError.server(404) }
        guard data.count <= limit else { throw UpdateError.tooLarge }
        progress(data.count / 2)
        progress(data.count)
        return data
    }
}

private final class Recorder: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [Double] = []
    func add(_ v: Double) { lock.lock(); values.append(v); lock.unlock() }
    var all: [Double] { lock.lock(); defer { lock.unlock() }; return values }
}

final class UpdateTests: XCTestCase {
    private let root = "https://ornek.test/content/"
    private var directory: URL!
    private var fetcher: FakeFetcher!
    private var store: ContentStore!
    private var service: UpdateService!

    override func setUp() {
        directory = Fixture.temporaryDirectory()
        fetcher = FakeFetcher()
        store = ContentStore(base: Fixture.baseURL, directory: directory)
        service = UpdateService(manifestURL: URL(string: root + "manifest.json")!, fetcher: fetcher, store: store, appVersion: "1.0.3")
    }

    override func tearDown() { try? FileManager.default.removeItem(at: directory) }

    private func publish(id: String = "ek", version: Int = 1, word: String = "zümrütüanka", file: String? = nil,
                         sha: String? = nil, minApp: String? = nil) throws -> PackInfo {
        let pack = ContentPack(id: id, version: version, title: "Ek", words: [.init(category: .noun, level: .hard, words: word)])
        let data = try JSONEncoder().encode(pack)
        let path = file ?? "packs/\(id).json"
        fetcher.files[root + path] = data
        let info = PackInfo(id: id, version: version, title: "Ek", summary: "", file: path, bytes: data.count,
                            sha256: sha ?? UpdateService.sha256(data), minAppVersion: minApp)
        fetcher.files[root + "manifest.json"] = try JSONEncoder().encode(ContentManifest(schema: 1, packs: [info]))
        return info
    }

    private func assertInstallFails(_ info: PackInfo, _ expected: UpdateError, line: UInt = #line) async {
        do {
            try await service.install([info]) { _ in }
            XCTFail("Hata bekleniyordu", line: line)
        } catch { XCTAssertEqual(error as? UpdateError, expected, line: line) }
        XCTAssertTrue(store.installedPacks().isEmpty, "Başarısız kurulum iz bırakmamalı", line: line)
    }

    func testInstallAddsWordsAndThenIsUpToDate() async throws {
        _ = try publish()
        let updates = try await service.availableUpdates()
        XCTAssertEqual(updates.map(\.id), ["ek"])
        let recorder = Recorder()
        try await service.install(updates) { recorder.add($0) }
        XCTAssertEqual(recorder.all.last, 1)
        XCTAssertEqual(recorder.all, recorder.all.sorted(), "İlerleme geri gitmemeli")
        XCTAssertTrue(WordBank(packs: try store.loadPacks()).isWord("zümrütüanka"))
        let again = try await service.availableUpdates()
        XCTAssertTrue(again.isEmpty)
        _ = try publish(version: 2, word: "gökkuşağı")
        let newer = try await service.availableUpdates()
        XCTAssertEqual(newer.first?.version, 2)
        try await service.install(newer) { _ in }
        let bank = WordBank(packs: try store.loadPacks())
        XCTAssertTrue(bank.isWord("gökkuşağı"))
        XCTAssertFalse(bank.isWord("zümrütüanka"), "Yeni sürüm eskisinin yerine geçmeli")
    }

    func testTamperedAndMismatchedPacksAreRejected() async throws {
        await assertInstallFails(try publish(sha: String(repeating: "0", count: 64)), .corrupted)
        let good = try publish()
        let renamed = PackInfo(id: "baska", version: 1, title: "", summary: "", file: good.file, bytes: good.bytes, sha256: good.sha256)
        await assertInstallFails(renamed, .mismatch)
        let huge = PackInfo(id: "ek", version: 1, title: "", summary: "", file: good.file, bytes: 50_000_000, sha256: good.sha256)
        await assertInstallFails(huge, .tooLarge)
    }

    func testOtherHostsAndPlainHTTPAreRejected() {
        XCTAssertThrowsError(try service.resolve("https://kotu.test/a.json"))
        XCTAssertThrowsError(try service.resolve("http://ornek.test/a.json"))
        XCTAssertEqual(try service.resolve("packs/a.json").absoluteString, root + "packs/a.json")
    }

    func testIncompatibleAndUnsafePacksAreHidden() async throws {
        _ = try publish(minApp: "1.0.10")
        var updates = try await service.availableUpdates()
        XCTAssertTrue(updates.isEmpty, "1.0.10, 1.0.3'ten yenidir")
        _ = try publish(minApp: "1.0.2")
        updates = try await service.availableUpdates()
        XCTAssertEqual(updates.count, 1)
        _ = try publish(id: "../kacak", file: "packs/x.json")
        updates = try await service.availableUpdates()
        XCTAssertTrue(updates.isEmpty)
    }

    func testNetworkErrorsSurface() async throws {
        fetcher.error = UpdateError.offline
        do { _ = try await service.availableUpdates(); XCTFail("Hata bekleniyordu") } catch { XCTAssertEqual(error as? UpdateError, .offline) }
        fetcher.error = nil
        fetcher.files[root + "manifest.json"] = Data("<html>".utf8)
        do { _ = try await service.availableUpdates(); XCTFail("Hata bekleniyordu") } catch { XCTAssertEqual(error as? UpdateError, .badManifest) }
    }

    func testReleaseCheck() async throws {
        let releases = ReleaseService(site: URL(string: "https://ornek.test/oyun")!, fetcher: fetcher)
        fetcher.files["https://ornek.test/oyun/surum.json"] = Data(#"{"version":"1.0.10","notes":["Yeni"]}"#.utf8)
        let release = try await releases.latest()
        XCTAssertTrue(release.isNewer(than: "1.0.9"))
        XCTAssertFalse(release.isNewer(than: "1.0.10"))
        XCTAssertFalse(release.isNewer(than: "1.1"))
        XCTAssertEqual(releases.installURL(for: release)?.absoluteString,
                       "itms-services://?action=download-manifest&url=https%3A%2F%2Fornek.test%2Foyun%2Fmanifest.plist%3Fv%3D1.0.10")
        fetcher.files["https://ornek.test/oyun/surum.json"] = Data(#"{"version":"1&url=x","notes":[]}"#.utf8)
        do { _ = try await releases.latest(); XCTFail("Bozuk sürüm kabul edilmemeli") } catch { XCTAssertEqual(error as? UpdateError, .badManifest) }
    }

    func testBrokenInstalledPackIsSkipped() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: directory.appendingPathComponent("ek.json"))
        XCTAssertEqual(try store.loadPacks().count, 1)
    }
}
