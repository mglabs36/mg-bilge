import Foundation

/// Yayındaki uygulama sürümü ve yenilikleri (kurulum sayfasının yanındaki surum.json).
public struct AppRelease: Codable, Equatable, Identifiable, Sendable {
    public let version: String
    public let notes: [String]

    public var id: String { version }
    public init(version: String, notes: [String]) { self.version = version; self.notes = notes }

    public func isNewer(than current: String) -> Bool { version.compare(current, options: .numeric) == .orderedDescending }

    /// Yalnızca rakam ve noktadan oluşan sürüm kabul edilir; bağlantıya başka bir şey sızamaz.
    var isValid: Bool { version.range(of: "^[0-9]+(\\.[0-9]+){1,3}$", options: .regularExpression) != nil }
}

public struct ReleaseService: Sendable {
    private let site: URL
    private let fetcher: ContentFetching

    public init(site: URL, fetcher: ContentFetching = NetworkFetcher()) { self.site = site; self.fetcher = fetcher }

    public func latest() async throws -> AppRelease {
        let data = try await fetcher.fetch(site.appendingPathComponent("surum.json"), limit: 50_000) { _ in }
        guard let release = try? JSONDecoder().decode(AppRelease.self, from: data), release.isValid else { throw UpdateError.badManifest }
        return release
    }

    /// iPhone'un kurulumu başlatan bağlantısı. Adres sunucudan gelen veriden değil, uygulamanın içinden alınır.
    public func installURL(for release: AppRelease) -> URL? {
        let manifest = site.appendingPathComponent("manifest.plist").absoluteString + "?v=" + release.version
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        guard let encoded = manifest.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return URL(string: "itms-services://?action=download-manifest&url=" + encoded)
    }
}
