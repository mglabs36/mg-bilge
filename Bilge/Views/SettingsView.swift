import BilgeCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @State private var isAskingToReset = false
    @State private var shownRelease: AppRelease?
    @State private var isCheckingRelease = false

    var body: some View {
        NavigationStack {
            TabPage(title: "Ayarlar") {
                NavigationLink { UpdateView(app: app) } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Kelime paketleri").font(.karo(.title3))
                            Text("Güncellemeleri Kontrol Et").font(.subheadline.weight(.semibold)).opacity(0.92)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "shippingbox.fill").font(.system(size: 36, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(20)
                    .background(GameMode.match.palette.gradient, in: Layout.shape(24))
                }
                .buttonStyle(CardButtonStyle())
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("guncelleme")

                Button(action: checkRelease) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Uygulama güncellemesi").font(.karo(.title3))
                            Text(app.newRelease.map { "\($0.version) sürümü hazır" } ?? "Yüklü sürüm \(AppEnvironment.appVersion)")
                                .font(.subheadline.weight(.semibold)).opacity(0.92)
                        }
                        Spacer(minLength: 0)
                        if isCheckingRelease { ProgressView().tint(.white) } else {
                            Image(systemName: "arrow.down.app.fill").font(.system(size: 36, weight: .bold))
                        }
                    }
                    .foregroundColor(.white)
                    .padding(20)
                    .background(GameMode.wheel.palette.gradient, in: Layout.shape(24))
                }
                .buttonStyle(CardButtonStyle())
                .disabled(isCheckingRelease)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("surum-denetle")

                ChoiceRow(title: "Tema", choices: ThemeChoice.allCases.map { ($0, $0.title) }, selection: $settings.theme).panel()

                VStack(spacing: 14) {
                    toggle("Ses efektleri", "speaker.wave.2.fill", Color(hex: 0x2B67C9), $settings.sound)
                    toggle("Titreşim", "iphone.radiowaves.left.and.right", Color(hex: 0xB45C08), $settings.haptics)
                    toggle("Süre sınırı", "timer", Color(hex: 0xC4412E), $settings.timed)
                    Text("Süre sınırı kapalıyken Bilgi Turu ve Kelime Zinciri süresiz oynanır.")
                        .font(.footnote).foregroundColor(.soluk).frame(maxWidth: .infinity, alignment: .leading)
                }
                .panel()

                VStack(spacing: 14) {
                    Button { withAnimation { settings.tutorialDone = false } } label: { row("Nasıl oynanır?", "graduationcap.fill", Color(hex: 0x2B67C9)) }
                        .buttonStyle(CardButtonStyle())
                        .accessibilityIdentifier("egitim-ac")
                    Divider()
                    NavigationLink { AboutView() } label: {
                        HStack { row("Hakkında", "info", Color(hex: 0x0B7D6C)); Image(systemName: "chevron.right").foregroundColor(.soluk) }
                    }
                    .buttonStyle(CardButtonStyle())
                    Divider()
                    Button { isAskingToReset = true } label: { row("İlerlemeyi sıfırla", "trash.fill", Color(hex: 0x7A1F2B)) }
                        .buttonStyle(CardButtonStyle())
                }
                .panel()
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $shownRelease) { AppUpdateSheet(release: $0) }
            .alert("Bütün ilerleme silinsin mi?", isPresented: $isAskingToReset) {
                Button("Sil", role: .destructive, action: app.resetProgress)
                Button("Vazgeç", role: .cancel) {}
            } message: { Text("Seviye, tüyler, seri ve başarımlar silinir. Bu geri alınamaz.") }
        }
    }

    private func checkRelease() {
        isCheckingRelease = true
        Task {
            defer { isCheckingRelease = false }
            do {
                if let release = try await app.checkRelease() { shownRelease = release } else { app.show("En güncel sürümü kullanıyorsun.", .success) }
            } catch { app.show(error.localizedDescription, .error) }
        }
    }

    private func row(_ title: String, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.subheadline.weight(.heavy)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(color, in: Layout.shape(11))
            Text(title).font(.body.weight(.semibold)).foregroundColor(.murekkep)
            Spacer(minLength: 0)
        }
    }

    private func toggle(_ title: String, _ symbol: String, _ color: Color, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) { row(title, symbol, color) }.tint(.ana)
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image("BilgeIkon").resizable().frame(width: 120, height: 120).clipShape(Layout.shape(27)).accessibilityHidden(true)
                VStack(spacing: 2) {
                    Text("Bilge").font(.system(.largeTitle, design: .rounded).weight(.black)).foregroundColor(.murekkep)
                    Text("Sürüm \(AppEnvironment.appVersion)").foregroundColor(.soluk)
                    Text("MGLabs by Mahsun").fontWeight(.semibold).foregroundColor(.soluk)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Kelime kaynakları").font(.karo(.headline))
                    Text("Kelime listesi ve türleri: Zemberek NLP, Ahmet A. Akın ve Mehmet D. Akın (Apache 2.0).")
                    Text("Zorluk seviyeleri: FrequencyWords, Hermit Dave; OpenSubtitles 2018 verisi (CC BY-SA 4.0). Bilge için süzülüp üç seviyeye ayrıldı.")
                    Text("Tanımlar, deyim ve atasözü açıklamaları Bilge için yazıldı.")
                }
                .font(.subheadline)
                .foregroundColor(.murekkep)
                .panel()
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle("Hakkında")
        .navigationBarTitleDisplayMode(.inline)
    }
}
