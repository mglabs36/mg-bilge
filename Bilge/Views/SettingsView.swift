import BilgeCore
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    /// Üç boyutlu dünyadan açılınca önceki oyunlara geçişi gösterir.
    var openClassic: (() -> Void)?
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: SettingsStore
    @State private var isAskingToReset = false
    @State private var shownRelease: AppRelease?
    @State private var isCheckingRelease = false
    @State private var isImporting = false
    @State private var backup: URL?

    var body: some View {
        NavigationStack {
            TabPage(title: "Ayarlar") {
                if let openClassic {
                    Button(action: openClassic) {
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Klasik oyunlar").font(.karo(.title3))
                                Text("Önceki sekiz oyun, seviyen ve defterin").font(.subheadline.weight(.semibold)).opacity(0.92)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "square.grid.2x2.fill").font(.system(size: 34, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(20)
                        .background(Palette.coal.gradient, in: Layout.shape(24)).ink(24)
                    }
                    .buttonStyle(CardButtonStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("klasik")
                }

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
                    .background(GameMode.match.palette.gradient, in: Layout.shape(24)).ink(24)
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
                    .background(GameMode.wheel.palette.gradient, in: Layout.shape(24)).ink(24)
                }
                .buttonStyle(CardButtonStyle())
                .disabled(isCheckingRelease)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("surum-denetle")

                ChoiceRow(title: "Tema", choices: ThemeChoice.allCases.map { ($0, $0.title) }, selection: $settings.theme).panel()

                VStack(spacing: 14) {
                    toggle(openClassic == nil ? "Ses efektleri" : "Klasik oyun sesleri", "speaker.wave.2.fill", Color(hex: 0x3A3448), $settings.sound)
                    toggle("Titreşim", "iphone.radiowaves.left.and.right", Color(hex: 0x3A3448), $settings.haptics)
                    toggle("Süre sınırı", "timer", Color(hex: 0xB0620A), $settings.timed)
                    Text("Süre sınırı klasik oyunlar içindir. Kapalıyken Bilgi Turu, Şimşek Turu ve Kelime Zinciri süresiz oynanır.")
                        .font(.footnote).foregroundColor(.soluk).frame(maxWidth: .infinity, alignment: .leading)
                }
                .panel()

                VStack(spacing: 14) {
                    Toggle(isOn: Binding(get: { settings.reminder }, set: setReminder)) { row("Günlük hatırlatma", "bell.fill", Color(hex: 0xB0620A)) }.tint(.ana)
                        .accessibilityIdentifier("hatirlatma")
                    if settings.reminder {
                        DatePicker("Saat", selection: reminderTime, displayedComponents: .hourAndMinute).font(.body.weight(.semibold)).foregroundColor(.murekkep)
                    }
                }
                .panel()

                VStack(spacing: 14) {
                    if let backup {
                        ShareLink(item: backup) { row("Yedek al", "square.and.arrow.up.fill", Color(hex: 0x3A3448)) }.buttonStyle(CardButtonStyle()).accessibilityIdentifier("yedek-al")
                    }
                    Divider()
                    Button { isImporting = true } label: { row("Yedekten yükle", "square.and.arrow.down.fill", Color(hex: 0x3A3448)) }.buttonStyle(CardButtonStyle())
                    Text("Yedek dosyasını Dosyalar'a ya da kendine gönderebilirsin. Yükleyince şu anki ilerlemenin yerine geçer.")
                        .font(.footnote).foregroundColor(.soluk).frame(maxWidth: .infinity, alignment: .leading)
                }
                .panel()
                .task(id: app.progress) { backup = try? app.backupFile() }
                .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
                    if case .success(let url) = result { app.restore(from: url) }
                }

                VStack(spacing: 14) {
                    if openClassic == nil {
                        Button { withAnimation { settings.tutorialDone = false } } label: { row("Nasıl oynanır?", "graduationcap.fill", Color(hex: 0x3A3448)) }
                            .buttonStyle(CardButtonStyle())
                            .accessibilityIdentifier("egitim-ac")
                        Divider()
                    }
                    NavigationLink { AboutView() } label: {
                        HStack { row("Hakkında", "info", Color(hex: 0x3A3448)); Image(systemName: "chevron.right").foregroundColor(.soluk) }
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
            } message: { Text("Büyük Sefer, eşyalar, seviye, tüyler ve başarımlar silinir. Bu geri alınamaz.") }
        }
    }

    private var reminderTime: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: settings.reminderMinutes / 60, minute: settings.reminderMinutes % 60, second: 0, of: Date()) ?? Date() },
                set: { date in
                    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                    settings.reminderMinutes = (c.hour ?? 20) * 60 + (c.minute ?? 0)
                    setReminder(true)
                })
    }

    private func setReminder(_ isOn: Bool) {
        settings.reminder = isOn
        guard isOn else { ReminderService.cancel(); return }
        Task {
            if await !ReminderService.schedule(minutes: settings.reminderMinutes) {
                settings.reminder = false
                app.show("Bildirim izni kapalı. iPhone Ayarları'ndan Bilge'ye izin ver.", .error)
            }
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
                    Text("Bilge").font(.karo(.largeTitle)).foregroundColor(.zeminUstu)
                    Text("Sürüm \(AppEnvironment.appVersion)").foregroundColor(.zeminSoluk)
                    Text("MGLabs by Mahsun").fontWeight(.semibold).foregroundColor(.zeminSoluk)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Kelime kaynakları").font(.karo(.headline))
                    Text("Kelime listesi ve türleri: Zemberek NLP, Ahmet A. Akın ve Mehmet D. Akın (Apache 2.0).")
                    Text("Zorluk seviyeleri: FrequencyWords, Hermit Dave; OpenSubtitles 2018 verisi (CC BY-SA 4.0). Bilge için süzülüp üç seviyeye ayrıldı.")
                    Text("Yazı tipleri: Archivo Black, Omnibus-Type; Fira Sans, Mozilla ve Carrois; Anton, Vernon Adams (SIL Open Font License 1.1).")
                    Text("Üç boyutlu dünya, bütün modelleri ve sesleriyle Bilge için kodla üretildi.")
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
