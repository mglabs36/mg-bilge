import Foundation

/// Uygulamayla gelen paketi ve indirilen paketleri diskten okur, yeni paketi güvenle kurar.
public struct ContentStore: Sendable {
    private let base: URL
    private let directory: URL

    public init(base: URL, directory: URL) { self.base = base; self.directory = directory }

    private func file(for id: String) -> URL { directory.appendingPathComponent(id + ".json") }

    /// Temel paket zorunludur; okunamayan ek paket oyunu durdurmaz, yalnızca atlanır.
    public func loadPacks() throws -> [ContentPack] {
        guard let data = try? Data(contentsOf: base) else { throw ContentError.missingBase }
        return [try ContentPack.decode(data)] + installedPacks()
    }

    public func installedPacks() -> [ContentPack] {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url), let pack = try? ContentPack.decode(data),
                      pack.id == url.deletingPathExtension().lastPathComponent else { return nil }
                return pack
            }
    }

    /// Doğrulanmış veriyi tek hamlede yazar; yarıda kesilirse eski paket yerinde kalır.
    public func install(_ data: Data, expecting info: PackInfo) throws -> ContentPack {
        let pack = try ContentPack.decode(data)
        guard pack.id == info.id, pack.version == info.version else { throw UpdateError.mismatch }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: file(for: pack.id), options: .atomic)
        return pack
    }

    public func removeAll() throws {
        if FileManager.default.fileExists(atPath: directory.path) { try FileManager.default.removeItem(at: directory) }
    }
}
