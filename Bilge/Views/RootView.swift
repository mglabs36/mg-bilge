import BilgeCore
import SwiftUI

/// Açılışta üç boyutlu dünya gelir; önceki oyunlar onun ayarlarından açılır.
struct RootView: View {
    /// Arayüz testleri önceki oyunları doğrudan açar.
    private static let startsClassic = UserDefaults.standard.bool(forKey: "klasik")
    /// Birim testleri yalnızca modelleri sınar; oyun boşuna çizilmesin.
    private static let isUnitTest = NSClassFromString("XCTestCase") != nil

    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if Self.startsClassic { classic } else if Self.isUnitTest { Color.zemin } else { WorldView() }
        }
        .tint(.ana)
        .preferredColorScheme(settings.theme.colorScheme)
        .task {
            await app.loadContent()
            await app.checkReleaseQuietly()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background { app.protect() }
            guard phase == .active else { return }
            app.refreshDay()
            Task { await app.checkReleaseQuietly() }
        }
    }

    private var classic: some View {
        ZStack {
            switch app.phase {
            case .loading: splash.transition(.opacity)
            case .ready: ClassicView().transition(.opacity)
            case .failed(let message): failure(message)
            }
        }
    }

    private var splash: some View {
        ZStack {
            Backdrop()
            VStack(spacing: 8) {
                MascotView(size: 190)
                Text("Bilge").font(.karo(size: 46)).foregroundColor(.white)
                ProgressView().tint(.white).accessibilityLabel("Kelimeler yükleniyor")
            }
        }
    }

    private func failure(_ message: String) -> some View {
        ZStack {
            Backdrop()
            VStack(spacing: 20) {
                MascotView(mood: .sad, size: 150)
                Text(message).font(.body.weight(.semibold)).multilineTextAlignment(.center).foregroundColor(.white)
                Button("Yeniden dene") { Task { await app.loadContent() } }.buttonStyle(PrimaryButtonStyle())
            }
            .padding(32)
            .readableWidth()
        }
    }
}
