import BilgeCore
import Foundation

/// Uygulamanın bağımlılıklarını tek yerde kurar. Testler kendi bileşenlerini verir.
@MainActor
struct AppEnvironment {
    /// İçerik güncellemelerinin okunduğu liste. Paketler bu dosyanın yanında durur.
    static let manifestURL = URL(string: "https://raw.githubusercontent.com/mglabs36/mg-bilge/main/content/manifest.json")!

    /// Uygulamanın kurulum sayfası; yeni sürüm bilgisi de buradadır.
    static let installSite = URL(string: "https://mglabs36.github.io/mg-bilge")!

    let progressStore: ProgressPersisting
    /// Uygulama silinse de kalan ikinci kopya; testlerde yoktur.
    var vault: ProgressVault?
    let contentStore: ContentStore
    let updates: UpdateService
    var releases: ReleaseService
    /// Açılışta kendiliğinden sürüm denetlensin mi (testlerde kapalı).
    var checksReleases = true
    let feedback: FeedbackPlaying
    let defaults: UserDefaults

    static var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0" }

    static func live() -> AppEnvironment {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        var environment = make(directory: support.appendingPathComponent("Bilge"), defaults: .standard)
        environment.vault = KeychainVault()
        return environment
    }

    /// Arayüz testleri her açılışta boş bir kayıtla başlar.
    static func uiTest() -> AppEnvironment {
        let suite = "bilge.uitest"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("uitest-" + UUID().uuidString)
        var environment = make(directory: dir, defaults: defaults)
        environment.checksReleases = false
        if let version = UserDefaults.standard.string(forKey: "sahteSurum") {
            let notes = ["Yepyeni simge ve tasarım", "Bilgi Turu'nda konu seçme", "Uygulama içinden güncelleme"]
            environment.releases = ReleaseService(site: installSite, fetcher: FixedReleaseFetcher(release: AppRelease(version: version, notes: notes)))
            environment.checksReleases = true
        }
        return environment
    }

    /// Arayüz testinde sunucunun yerine geçer.
    private struct FixedReleaseFetcher: ContentFetching {
        let release: AppRelease
        func fetch(_ url: URL, limit: Int, progress: @escaping @Sendable (Int) -> Void) async throws -> Data { try JSONEncoder().encode(release) }
    }

    private static func make(directory: URL, defaults: UserDefaults) -> AppEnvironment {
        // Dosya yoksa yol yine geçerlidir; ContentStore anlaşılır bir hata verir.
        let base = Bundle.main.url(forResource: "temel", withExtension: "json") ?? Bundle.main.bundleURL.appendingPathComponent("temel.json")
        let content = ContentStore(base: base, directory: directory.appendingPathComponent("paketler"))
        return AppEnvironment(progressStore: ProgressStore(directory: directory), contentStore: content,
                              updates: UpdateService(manifestURL: manifestURL, store: content, appVersion: appVersion),
                              releases: ReleaseService(site: installSite),
                              feedback: FeedbackPlayer(), defaults: defaults)
    }
}
