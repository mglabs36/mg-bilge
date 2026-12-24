import BilgeCore
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch app.phase {
            case .loading: splash.transition(.opacity)
            case .ready:
                if settings.tutorialDone { tabs.transition(.opacity) } else {
                    TutorialView { withAnimation(.easeInOut(duration: 0.4)) { settings.tutorialDone = true } }.transition(.opacity)
                }
            case .failed(let message): failure(message)
            }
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

    private var tabs: some View {
        TabView {
            HomeView().tabItem { Label("Oyna", systemImage: "gamecontroller.fill") }.toolbarBackground(Color.zemin, for: .tabBar)
            QuestsView().tabItem { Label("Görevler", systemImage: "checklist") }.toolbarBackground(Color.zemin, for: .tabBar)
            ProfileView().tabItem { Label("Gelişim", systemImage: "chart.bar.fill") }.toolbarBackground(Color.zemin, for: .tabBar)
            SettingsView().tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }.toolbarBackground(Color.zemin, for: .tabBar)
        }
        .toasts()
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
