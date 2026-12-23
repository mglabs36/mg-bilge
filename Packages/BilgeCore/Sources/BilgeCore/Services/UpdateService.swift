import CryptoKit
import Foundation

public struct PackInfo: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let version: Int
    public let title: String
    public let summary: String
    /// Manifest dosyasına göre göreli yol.
    public let file: String
    public let bytes: Int
    public let sha256: String
    public let minAppVersion: String?
    /// Listede gösterilen SF simgesi ve içerik sayısı.
    public let symbol: String?
    public let items: Int?

    public init(id: String, version: Int, title: String, summary: String, file: String, bytes: Int, sha256: String,
                minAppVersion: String? = nil, symbol: String? = nil, items: Int? = nil) {
        self.symbol = symbol; self.items = items
        self.id = id; self.version = version; self.title = title; self.summary = summary
        self.file = file; self.bytes = bytes; self.sha256 = sha256; self.minAppVersion = minAppVersion
    }
}

public struct ContentManifest: Codable, Sendable {
    public let schema: Int
    public let packs: [PackInfo]
    public init(schema: Int, packs: [PackInfo]) { self.schema = schema; self.packs = packs }
}

public enum UpdateError: LocalizedError, Equatable {
    case offline, server(Int), badManifest, tooLarge, corrupted, mismatch, storage

    public var errorDescription: String? {
        switch self {
        case .offline: return "İnternete ulaşılamadı. Bağlantını denetleyip yeniden dene."
        case .server: return "Güncelleme sunucusu şu an yanıt vermiyor. Biraz sonra yeniden dene."
        case .badManifest: return "Güncelleme listesi okunamadı. Biraz sonra yeniden dene."
        case .tooLarge: return "Paket beklenenden büyük olduğu için indirme durduruldu."
        case .corrupted: return "İndirilen paket eksik ya da değişmiş. Yüklenmedi, yeniden deneyebilirsin."
        case .mismatch: return "Paketin kimliği listeyle uyuşmuyor. Yüklenmedi."
        case .storage: return "Paket kaydedilemedi. Telefonunda boş yer olduğundan emin ol."
        }
    }
}

/// Ağ katmanı; testlerde sahtesiyle değiştirilir.
public protocol ContentFetching: Sendable {
    /// Veriyi parça parça indirir, `limit` baytı aşarsa durur.
    func fetch(_ url: URL, limit: Int, progress: @escaping @Sendable (Int) -> Void) async throws -> Data
}

public struct NetworkFetcher: ContentFetching {
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 120
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    public func fetch(_ url: URL, limit: Int, progress: @escaping @Sendable (Int) -> Void) async throws -> Data {
        do {
            let (bytes, response) = try await session.bytes(from: url)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else { throw UpdateError.server(status) }
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > limit { throw UpdateError.tooLarge }
                if data.count % 4_096 == 0 { progress(data.count) }
            }
            progress(data.count)
            return data
        } catch let error as UpdateError {
            throw error
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is URLError {
            throw UpdateError.offline
        }
    }
}

/// Yeni içerik paketlerini bulur, indirir, doğrular ve kurar.
///
/// Güvenlik: yalnızca HTTPS ve manifestle aynı sunucu; boyut sınırı; SHA-256 özeti; içerik doğrulaması.
/// Hiçbir adım tamamlanmadan yüklü içeriğe dokunulmaz.
public struct UpdateService: Sendable {
    static let maxManifestBytes = 200_000
    static let maxPackBytes = 5_000_000

    private let manifestURL: URL
    private let fetcher: ContentFetching
    private let store: ContentStore
    private let appVersion: String

    public init(manifestURL: URL, fetcher: ContentFetching = NetworkFetcher(), store: ContentStore, appVersion: String) {
        self.manifestURL = manifestURL; self.fetcher = fetcher; self.store = store; self.appVersion = appVersion
    }

    /// Yüklü olmayan ya da daha yeni sürümü çıkmış paketler.
    public func availableUpdates() async throws -> [PackInfo] {
        let data = try await fetcher.fetch(manifestURL, limit: Self.maxManifestBytes) { _ in }
        guard let manifest = try? JSONDecoder().decode(ContentManifest.self, from: data),
              manifest.schema == ContentPack.supportedSchema else { throw UpdateError.badManifest }
        let installed = Dictionary(((try? store.loadPacks()) ?? store.installedPacks()).map { ($0.id, $0.version) }, uniquingKeysWith: max)
        return manifest.packs.filter { pack in
            ContentPack.isValidID(pack.id) && pack.version > (installed[pack.id] ?? 0) && isCompatible(pack)
        }
    }

    /// Paketleri sırayla kurar. `progress` 0–1 arasıdır ve toplam bayta göre ilerler.
    public func install(_ packs: [PackInfo], progress: @escaping @Sendable (Double) -> Void) async throws {
        let total = Double(max(1, packs.reduce(0) { $0 + $1.bytes }))
        var done = 0
        for pack in packs {
            try Task.checkCancellation()
            guard pack.bytes > 0, pack.bytes <= Self.maxPackBytes else { throw UpdateError.tooLarge }
            let url = try resolve(pack.file)
            let base = done
            let data = try await fetcher.fetch(url, limit: pack.bytes) { progress(min(1, Double(base + $0) / total)) }
            guard data.count == pack.bytes, Self.sha256(data) == pack.sha256.lowercased() else { throw UpdateError.corrupted }
            try Task.checkCancellation()
            do { _ = try store.install(data, expecting: pack) } catch is CocoaError { throw UpdateError.storage }
            done += pack.bytes
            progress(min(1, Double(done) / total))
        }
    }

    /// Göreli yolu çözer; başka sunucuya ya da şifresiz bağlantıya izin vermez.
    func resolve(_ path: String) throws -> URL {
        guard let url = URL(string: path, relativeTo: manifestURL)?.absoluteURL,
              url.scheme == "https", url.host == manifestURL.host else { throw UpdateError.badManifest }
        return url
    }

    private func isCompatible(_ pack: PackInfo) -> Bool {
        guard let needed = pack.minAppVersion else { return true }
        return appVersion.compare(needed, options: .numeric) != .orderedAscending
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
