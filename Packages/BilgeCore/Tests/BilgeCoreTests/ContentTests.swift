import XCTest
@testable import BilgeCore

final class ContentTests: XCTestCase {
    func testTurkishCaseRules() {
        XCTAssertEqual(Turkish.upper("ışık içi"), "IŞIK İÇİ")
        XCTAssertEqual(Turkish.normalize("  İSTANBUL "), "istanbul")
        XCTAssertEqual(Turkish.normalize("ILIK"), "ılık")
        XCTAssertFalse(Turkish.isPlayable("wax"))
        XCTAssertEqual(Set(Turkish.keyboardRows.flatMap { $0 }), Set(Turkish.alphabet))
    }

    func testBasePackHasRequiredSizeAndBalance() {
        let bank = Fixture.bank
        XCTAssertTrue((5_000...10_000).contains(bank.entries.count), "\(bank.entries.count)")
        for level in Difficulty.allCases {
            for category in [WordCategory.noun, .verb, .adjective, .adverb] {
                XCTAssertTrue(bank.entries.contains { $0.level == level && $0.category == category }, "\(category) \(level)")
            }
        }
        XCTAssertGreaterThanOrEqual(bank.idioms.count, 100)
        XCTAssertGreaterThanOrEqual(bank.meanings.count, 300)
    }

    func testPackRejectsBadContent() {
        XCTAssertThrowsError(try ContentPack.decode(Data("{".utf8))) { XCTAssertEqual($0 as? ContentError, .unreadable) }
        XCTAssertThrowsError(try ContentPack(schema: 9, id: "a", title: "A", idioms: []).validate()) {
            XCTAssertEqual($0 as? ContentError, .unsupportedSchema(9))
        }
        XCTAssertThrowsError(try ContentPack(id: "../x", title: "A").validate())
        XCTAssertThrowsError(try ContentPack(id: "a", title: "A").validate())
        XCTAssertThrowsError(try ContentPack(id: "a", title: "A", words: [.init(category: .noun, level: .easy, words: "kalem w4x")]).validate())
    }

    func testPublishedPacksMatchManifest() throws {
        let manifest = try JSONDecoder().decode(ContentManifest.self, from: Data(contentsOf: Fixture.contentURL.appendingPathComponent("manifest.json")))
        XCTAssertFalse(manifest.packs.isEmpty)
        XCTAssertEqual(Set(manifest.packs.map(\.id)).count, manifest.packs.count)
        for info in manifest.packs {
            let data = try Data(contentsOf: Fixture.contentURL.appendingPathComponent(info.file))
            XCTAssertEqual(data.count, info.bytes)
            XCTAssertEqual(UpdateService.sha256(data), info.sha256)
            let pack = try ContentPack.decode(data)
            XCTAssertEqual(pack.id, info.id)
            XCTAssertEqual(pack.version, info.version)
        }
    }
}
