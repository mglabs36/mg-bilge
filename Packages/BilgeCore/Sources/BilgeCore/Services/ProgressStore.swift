import Foundation

public protocol ProgressPersisting: Sendable {
    /// Kayıt yoksa ya da okunamıyorsa nil.
    func loadIfPresent() -> PlayerProgress?
    func save(_ progress: PlayerProgress) throws
    func reset() throws
}

extension ProgressPersisting {
    public func loadIfPresent() -> PlayerProgress? { loadIfPresent() ?? PlayerProgress() }
}

/// Yedek dosyasını açar ve kapatır.
public enum ProgressBackup {
    public static func encode(_ progress: PlayerProgress) throws -> Data { try JSONEncoder().encode(progress) }
    public static func decode(_ data: Data) throws -> PlayerProgress {
        guard data.count < 5_000_000, let p = try? JSONDecoder().decode(PlayerProgress.self, from: data) else { throw ContentError.unreadable }
        return p
    }
}

/// İlerlemeyi JSON dosyasında tutar. Dosya bozulursa bir önceki kayda döner.
public struct ProgressStore: ProgressPersisting {
    private let file: URL
    private var backup: URL { file.appendingPathExtension("yedek") }

    public init(directory: URL) { file = directory.appendingPathComponent("ilerleme.json") }

    public func load() -> PlayerProgress {
        for url in [file, backup] {
            if let data = try? Data(contentsOf: url), let p = try? JSONDecoder().decode(PlayerProgress.self, from: data) { return p }
        }
        return nil
    }

    public func save(_ progress: PlayerProgress) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(progress)
        // Yalnızca okunabilen bir kayıt yedeğe alınır; bozuk dosya sağlam yedeğin üzerine yazılmaz.
        if let old = try? Data(contentsOf: file), (try? JSONDecoder().decode(PlayerProgress.self, from: old)) != nil {
            try? old.write(to: backup, options: .atomic)
        }
        try data.write(to: file, options: .atomic)
    }

    public func reset() throws {
        for url in [file, backup] where FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }
}
