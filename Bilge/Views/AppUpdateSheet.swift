import BilgeCore
import SwiftUI

/// Yeni uygulama sürümü: yenilikleri gösterir ve iPhone'un kurulumunu başlatır.
struct AppUpdateSheet: View {
    let release: AppRelease
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var hasStarted = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    MagicBookView(mood: .happy, size: 170).padding(.top, 24)
                    VStack(spacing: 4) {
                        Text("Yeni sürüm hazır").font(.system(.largeTitle, design: .rounded).weight(.black))
                        Text("\(AppEnvironment.appVersion) → \(release.version)").font(.karo(.title3)).monospacedDigit().foregroundColor(.kehribar)
                            .accessibilityLabel("\(AppEnvironment.appVersion) sürümünden \(release.version) sürümüne")
                    }
                    .foregroundColor(.white)
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(release.notes, id: \.self) { note in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Image(systemName: "sparkle").font(.footnote.weight(.black)).foregroundColor(.kehribarAlt).accessibilityHidden(true)
                                Text(note).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .panel(color: GameMode.wheel.palette.surface)
                    if hasStarted {
                        Text("Çıkan soruda Yükle'ye dokun, sonra ana ekrana dön. Kurulum simgenin üstünde görünür, ilerlemen korunur.")
                            .font(.subheadline.weight(.semibold)).foregroundColor(.white).multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 20)
                .readableWidth()
            }
            VStack(spacing: 10) {
                Button(hasStarted ? "Yeniden başlat" : "Şimdi güncelle", action: install).buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("surum-kur")
                Button("Daha sonra") { dismiss() }.font(.karo(.subheadline)).foregroundColor(.white).frame(minHeight: 44)
                    .accessibilityIdentifier("surum-sonra")
            }
            .padding(.horizontal, 20)
            .readableWidth()
        }
        .background(Backdrop(palette: GameMode.wheel.palette))
    }

    private func install() {
        guard let url = app.releases.installURL(for: release) else { return }
        openURL(url) { accepted in
            if accepted { withAnimation { hasStarted = true } } else { app.show("Kurulum başlatılamadı. Safari'den kurulum sayfasını açmayı dene.", .error) }
        }
    }
}
