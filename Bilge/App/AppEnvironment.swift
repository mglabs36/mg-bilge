import BilgeCore
import Foundation

/// Uygulamanın bağımlılıklarını tek yerde kurar. Testler kendi bileşenlerini verir.
@MainActor
struct AppEnvironment {
    /// İçerik güncellemelerinin okunduğu liste. Paketler bu dosyanın yanında durur.
    static let manifestURL = URL(string: "https://raw.githubusercontent.com/mglabs36/mg-bilge/main/content/manifest.json")!

    let progressStore: ProgressPersisting
    let contentStore: ContentStore
    let updates: UpdateService
    let feedback: FeedbackPlaying
    let defaults: UserDefaults

    static var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0" }

    static func live() -> AppEnvironment {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return make(directory: support.appendingPathComponent("Bilge"), defaults: .standard)
    }

    /// Arayüz testleri her açılışta boş bir kayıtla başlar.
    static func uiTest() -> AppEnvironment {
        let suite = "bilge.uitest"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("uitest-" + UUID().uuidString)
        return make(directory: dir, defaults: defaults)
    }

    private static func make(directory: URL, defaults: UserDefaults) -> AppEnvironment {
        // Dosya yoksa yol yine geçerlidir; ContentStore anlaşılır bir hata verir.
        let base = Bundle.main.url(forResource: "temel", withExtension: "json") ?? Bundle.main.bundleURL.appendingPathComponent("temel.json")
        let content = ContentStore(base: base, directory: directory.appendingPathComponent("paketler"))
        return AppEnvironment(progressStore: ProgressStore(directory: directory), contentStore: content,
                              updates: UpdateService(manifestURL: manifestURL, store: content, appVersion: appVersion),
                              feedback: FeedbackPlayer(), defaults: defaults)
    }
}
