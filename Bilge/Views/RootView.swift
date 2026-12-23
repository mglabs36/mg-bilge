import BilgeCore
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch app.phase {
            case .loading: splash
            case .ready: tabs
            case .failed(let message): failure(message)
            }
        }
        .tint(.kobalt)
        .preferredColorScheme(settings.theme.colorScheme)
        .task { await app.loadContent() }
        .onChange(of: scenePhase) { if $0 == .active { app.refreshDay() } }
    }

    private var tabs: some View {
        TabView {
            HomeView().tabItem { Label("Oyna", systemImage: "gamecontroller.fill") }
            QuestsView().tabItem { Label("Görevler", systemImage: "checklist") }
            ProfileView().tabItem { Label("Gelişim", systemImage: "chart.bar.fill") }
            SettingsView().tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }
        }
        .toasts()
    }

    private var splash: some View {
        VStack(spacing: 20) {
            AppLogo(size: 120)
            ProgressView().accessibilityLabel("Kelimeler yükleniyor")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.zemin.ignoresSafeArea())
    }

    private func failure(_ message: String) -> some View {
        VStack(spacing: 20) {
            AppLogo(size: 88)
            Text(message).multilineTextAlignment(.center).foregroundColor(.murekkep)
            Button("Yeniden dene") { Task { await app.loadContent() } }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(32)
        .readableWidth()
        .frame(maxHeight: .infinity)
        .background(Color.zemin.ignoresSafeArea())
    }
}

struct AppLogo: View {
    let size: CGFloat

    var body: some View {
        Image("BilgeIkon").resizable().frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .accessibilityHidden(true)
    }
}
