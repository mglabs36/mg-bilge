import Foundation
import XCTest
@testable import BilgeCore

enum Fixture {
    /// Uygulamayla gelen gerçek kelime dosyası; testler oyunun gördüğü veriyle çalışır.
    static let baseURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Bilge/Resources/temel.json")
    static let contentURL = baseURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("content")
    static let pack: ContentPack = { try! ContentPack.decode(Data(contentsOf: baseURL)) }()
    static let bank = WordBank(packs: [pack])

    static func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("bilge-" + UUID().uuidString)
    }

    static func day(_ text: String) -> DayKey {
        let f = ISO8601DateFormatter()
        return DayKey(f.date(from: text + "T12:00:00Z")!)
    }
}
