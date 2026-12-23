import Foundation

public protocol ProgressPersisting: Sendable {
    func load() -> PlayerProgress
    func save(_ progress: PlayerProgress) throws
    func reset() throws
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
        return PlayerProgress()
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
