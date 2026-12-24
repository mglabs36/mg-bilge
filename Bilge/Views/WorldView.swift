import BilgeCore
import SwiftUI
import WebKit

/// Üç boyutlu dünya: `Dunya` klasöründeki WebGL oyunu bütün ekranda çalıştırır, kaydını uygulamaya yazar.
struct WorldView: View {
    /// Oyunun uygulamadan istediği ekranlar.
    private enum Sheet: Identifiable {
        case settings, release(AppRelease)
        var id: String { if case .release(let r) = self { return r.version } else { return "ayarlar" } }
    }

    static let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Dunya")

    @EnvironmentObject private var app: AppModel
    @State private var sheet: Sheet?
    @State private var isClassicOpen = false
    @State private var wantsClassic = false
    /// Arayüz testleri oyunun nerede olduğunu buradan okur.
    @State private var stage = "yükleniyor"

    var body: some View {
        ZStack {
            Color(hex: 0x05040D)
            if let page = Self.page {
                WorldWebView(page: page, save: app.worldSave, version: app.worldVersion, release: app.newRelease?.version,
                             isPaused: sheet != nil || isClassicOpen, onEvent: handle)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
        .overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("-uitest") {
                Text(stage).font(.system(size: 1)).opacity(0.02).accessibilityIdentifier("dunya-durum").allowsHitTesting(false)
            }
        }
        .sheet(item: $sheet, onDismiss: { if wantsClassic { wantsClassic = false; isClassicOpen = true } }) { item in
            Group {
                switch item {
                case .settings: SettingsView(openClassic: { wantsClassic = true; sheet = nil }).toasts()
                case .release(let release): AppUpdateSheet(release: release)
                }
            }
            .environmentObject(app).environmentObject(app.settings)
        }
        .fullScreenCover(isPresented: $isClassicOpen) {
            ClassicView(close: { isClassicOpen = false }).environmentObject(app).environmentObject(app.settings)
        }
    }

    private func handle(_ event: WorldWebView.Event) {
        switch event {
        case .saved(let json): app.saveWorld(json)
        case .haptic(let strength): app.feedback.thump(strength)
        case .settings: sheet = .settings
        case .release: if let release = app.newRelease { sheet = .release(release) }
        case .stage(let name): stage = name
        }
    }
}

/// Önceki oyunlar: seviye, tüyler ve defter olduğu gibi durur.
struct ClassicView: View {
    var close: (() -> Void)?
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ZStack {
            if settings.tutorialDone { tabs.transition(.opacity) } else {
                TutorialView { withAnimation(.easeInOut(duration: 0.4)) { settings.tutorialDone = true } }.transition(.opacity)
            }
        }
        .tint(.ana)
        .preferredColorScheme(settings.theme.colorScheme)
    }

    private var tabs: some View {
        TabView {
            page(HomeView()).tabItem { Label("Oyna", systemImage: "gamecontroller.fill") }
            page(QuestsView()).tabItem { Label("Görevler", systemImage: "checklist") }
            page(ProfileView()).tabItem { Label("Gelişim", systemImage: "chart.bar.fill") }
            page(SettingsView()).tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }
        }
        .toasts()
    }

    private func page<Content: View>(_ content: Content) -> some View {
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if let close {
                    Button(action: close) {
                        Label("Dünyaya dön", systemImage: "chevron.left").font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).padding(.horizontal, 20)
                    }
                    .foregroundColor(.ana)
                    .background(Color.zemin)
                    .accessibilityIdentifier("dunyaya-don")
                }
            }
            .toolbarBackground(Color.zemin, for: .tabBar)
    }
}

/// Oyun sayfasını taşıyan WKWebView ve iki yönlü köprüsü.
struct WorldWebView: UIViewRepresentable {
    enum Event { case saved(String), haptic(Double), settings, release, stage(String) }

    let page: URL
    let save: String
    let version: Int
    let release: String?
    let isPaused: Bool
    let onEvent: (Event) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.add(WeakHandler(context.coordinator), name: "bilge")
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        web.accessibilityIdentifier = "dunya"
        context.coordinator.load(in: web)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let coordinator = context.coordinator, old = coordinator.parent
        coordinator.parent = self
        if old.version != version { coordinator.load(in: web); return }
        if old.release != release || old.isPaused != isPaused { coordinator.sync(web) }
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: WorldWebView
        /// Yeni sayfa hazır olana dek eski sayfanın gecikmiş kaydı yok sayılır.
        private var isReady = false

        init(_ parent: WorldWebView) { self.parent = parent }

        func load(in web: WKWebView) {
            isReady = false
            let controller = web.configuration.userContentController
            controller.removeAllUserScripts()
            // Dize dizisi olarak kodlanır; kayıttaki tırnak ve satır sonları betiği bozamaz.
            let quoted = (try? JSONEncoder().encode([parent.save])).flatMap { String(data: $0, encoding: .utf8) } ?? "[\"{}\"]"
            controller.addUserScript(WKUserScript(source: "window.BILGE_KAYIT=\(quoted)[0];", injectionTime: .atDocumentStart, forMainFrameOnly: true))
            web.loadFileURL(parent.page, allowingReadAccessTo: parent.page.deletingLastPathComponent())
        }

        func sync(_ web: WKWebView) {
            guard isReady else { return }
            let release = parent.release.map { "'" + $0.filter { $0.isNumber || $0 == "." } + "'" } ?? "null"
            web.evaluateJavaScript("yeniSurum(\(release));oyunDurdur(\(parent.isPaused));", completionHandler: nil)
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any], let kind = body["tur"] as? String else { return }
            switch kind {
            case "hazir":
                isReady = true
                parent.onEvent(.stage(kind))
                if let web = message.webView { sync(web) }
            case "kayit": if isReady, let json = body["veri"] as? String { parent.onEvent(.saved(json)) }
            case "titre": parent.onEvent(.haptic((body["guc"] as? Double ?? 8) > 20 ? 1 : 0.5))
            case "ayarlar": parent.onEvent(.settings)
            case "surum": parent.onEvent(.release)
            case "hata": parent.onEvent(.stage("hata: \(body["yazi"] as? String ?? "")"))
            default: parent.onEvent(.stage(kind))
            }
        }

        /// iOS bellek için sayfayı kapatırsa oyun son kayıttan yeniden açılır.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { load(in: webView) }
    }

    /// WKUserContentController dinleyicisini bırakmaz; araya giren zayıf bağ bellek sızıntısını önler.
    private final class WeakHandler: NSObject, WKScriptMessageHandler {
        weak var target: WKScriptMessageHandler?
        init(_ target: WKScriptMessageHandler) { self.target = target }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) { target?.userContentController(controller, didReceive: message) }
    }
}
