import BilgeCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @State private var isAskingToReset = false

    var body: some View {
        NavigationStack {
            List {
                Section("Görünüm") {
                    Picker("Tema", selection: $settings.theme) {
                        ForEach(ThemeChoice.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("tema")
                }
                Section {
                    Toggle("Ses efektleri", isOn: $settings.sound)
                    Toggle("Titreşim", isOn: $settings.haptics)
                    Toggle("Süre sınırı", isOn: $settings.timed)
                } header: { Text("Oyun") } footer: { Text("Süre sınırı kapalıyken Bilgi Turu ve Kelime Zinciri süresiz oynanır.") }
                Section("İçerik") {
                    NavigationLink { UpdateView(app: app) } label: { Label("Güncellemeleri Kontrol Et", systemImage: "arrow.down.circle") }
                        .accessibilityIdentifier("guncelleme")
                }
                Section {
                    NavigationLink { AboutView() } label: { Label("Hakkında", systemImage: "info.circle") }
                    Button("İlerlemeyi sıfırla", role: .destructive) { isAskingToReset = true }.foregroundColor(.mercan)
                }
            }
            .bilgeList(title: "Ayarlar")
            .alert("Bütün ilerleme silinsin mi?", isPresented: $isAskingToReset) {
                Button("Sil", role: .destructive, action: app.resetProgress)
                Button("Vazgeç", role: .cancel) {}
            } message: { Text("Seviye, tüyler, seri ve başarımlar silinir. Bu geri alınamaz.") }
        }
    }
}

struct UpdateView: View {
    @StateObject private var model: UpdateViewModel
    @EnvironmentObject private var app: AppModel

    init(app: AppModel) { _model = StateObject(wrappedValue: UpdateViewModel(app: app)) }

    var body: some View {
        List {
            Section { status.padding(.vertical, 8) }
            let installed = app.installedPacks()
            Section("Yüklü paketler") {
                packRow("Temel Paket", "Uygulamayla gelir")
                ForEach(installed, id: \.id) { packRow($0.title, "Sürüm \($0.version)") }
            }
        }
        .bilgeList(title: "Güncellemeler")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if model.state == .idle { model.check() } }
        .onDisappear { if model.isBusy { model.cancel() } }
    }

    @ViewBuilder private var status: some View {
        switch model.state {
        case .idle:
            retry("Güncellemeleri Kontrol Et")
        case .checking:
            HStack(spacing: 12) { ProgressView(); Text("Yeni paketler aranıyor") }
        case .upToDate:
            message("checkmark.circle.fill", .turkuaz, "Kelime paketlerin güncel.")
        case .available(let packs):
            VStack(alignment: .leading, spacing: 16) {
                ForEach(packs) { pack in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pack.title).font(.karo(.headline)).foregroundColor(.murekkep)
                        Text(pack.summary).font(.subheadline).foregroundColor(.soluk)
                        Text(ByteCountFormatter.string(fromByteCount: Int64(pack.bytes), countStyle: .file)).font(.footnote).foregroundColor(.soluk)
                    }
                }
                Button("İndir ve yükle") { model.install(packs) }.buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("indir")
            }
        case .downloading(let fraction):
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text("İndiriliyor"); Spacer(); Text("%\(Int(fraction * 100))").monospacedDigit() }
                Bar(fraction: fraction, tint: .kobalt)
                Button("Vazgeç", action: model.cancel).buttonStyle(SecondaryButtonStyle())
            }
        case .installed(let titles):
            message("checkmark.circle.fill", .turkuaz, "\(titles.joined(separator: ", ")) yüklendi. Yeni kelimeler oyunda.")
        case .failed(let reason):
            VStack(alignment: .leading, spacing: 16) {
                message("exclamationmark.triangle.fill", .mercan, reason)
                retry("Yeniden dene")
            }
        }
    }

    private func retry(_ title: String) -> some View { Button(title, action: model.check).buttonStyle(PrimaryButtonStyle()) }

    private func message(_ symbol: String, _ tint: Color, _ text: String) -> some View {
        Label { Text(text).foregroundColor(.murekkep) } icon: { Image(systemName: symbol).foregroundColor(tint) }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("guncelleme-durum")
    }

    private func packRow(_ title: String, _ detail: String) -> some View {
        HStack { Text(title).foregroundColor(.murekkep); Spacer(); Text(detail).foregroundColor(.soluk) }
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    AppLogo(size: 72)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bilge").font(.karo(.title2)).foregroundColor(.murekkep)
                        Text("Sürüm \(AppEnvironment.appVersion)").foregroundColor(.soluk)
                        Text("MGLabs by Mahsun").foregroundColor(.soluk)
                    }
                }
                .padding(.vertical, 6)
            }
            Section("Kelime kaynakları") {
                Text("Kelime listesi ve türleri: Zemberek NLP, Ahmet A. Akın ve Mehmet D. Akın (Apache 2.0).")
                Text("Zorluk seviyeleri: FrequencyWords, Hermit Dave; OpenSubtitles 2018 verisi (CC BY-SA 4.0). Bilge için süzülüp üç seviyeye ayrıldı.")
                Text("Tanımlar ve deyim açıklamaları Bilge için yazıldı.")
            }
            .font(.subheadline)
            .foregroundColor(.murekkep)
        }
        .bilgeList(title: "Hakkında")
        .navigationBarTitleDisplayMode(.inline)
    }
}
