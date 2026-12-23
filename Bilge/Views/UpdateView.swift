import BilgeCore
import SwiftUI

/// Kelime paketleri: yenileri bulur, tek tek ya da topluca indirir.
struct UpdateView: View {
    @StateObject private var model: UpdateViewModel
    @EnvironmentObject private var app: AppModel

    init(app: AppModel) { _model = StateObject(wrappedValue: UpdateViewModel(app: app)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                status
                if !model.available.isEmpty {
                    heading("Yeni paketler", "\(model.available.count)")
                    LazyVStack(spacing: 12) {
                        ForEach(model.available) { pack in
                            newRow(pack).transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 0.8).combined(with: .opacity)))
                        }
                    }
                }
                heading("Yüklü paketler", "\(app.installed.count + 1)")
                LazyVStack(spacing: 10) {
                    installedRow("Temel Paket", "Uygulamayla gelir")
                    ForEach(app.installed) { installedRow($0.title, "\($0.items) içerik, sürüm \($0.version)") }
                }
            }
            .padding(18)
            .readableWidth()
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: model.available)
        }
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle("Kelime Paketleri")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear { if model.phase == .idle { model.check() } }
        .onDisappear { model.cancel() }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                OwlView(mood: mood, size: 78)
                Text(message).font(.karo(.headline)).foregroundColor(.white).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guncelleme-durum")
                Spacer(minLength: 0)
            }
            if let progress = model.progress {
                HStack(spacing: 10) {
                    Bar(fraction: progress, tint: .kehribar, track: .black.opacity(0.25), height: 14)
                    Text("%\(Int(progress * 100))").font(.karo(.subheadline)).monospacedDigit().foregroundColor(.white)
                }
                Button("Vazgeç", action: model.cancel).buttonStyle(SecondaryButtonStyle())
            } else if model.phase == .checking {
                ProgressView().tint(.white)
            } else if model.available.count > 1 {
                Button("Hepsini indir (\(ByteCountFormatter.string(fromByteCount: Int64(model.available.reduce(0) { $0 + $1.bytes }), countStyle: .file)))") {
                    model.install(model.available)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("hepsini-indir")
            } else if model.available.isEmpty {
                Button("Güncellemeleri Kontrol Et", action: model.check).buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(18)
        .background(GameMode.match.palette.gradient, in: Layout.shape(26))
    }

    private var mood: OwlView.Mood {
        if case .failed = model.phase { return .sad }
        return model.phase == .ready && model.available.isEmpty ? .happy : .calm
    }

    private var message: String {
        if model.progress != nil { return "İndiriliyor" }
        switch model.phase {
        case .idle, .checking: return "Yeni paketler aranıyor"
        case .failed(let reason): return reason
        case .ready: return model.available.isEmpty ? "Bütün paketler yüklü" : "\(model.available.count) yeni paket var"
        }
    }

    private func heading(_ title: String, _ count: String) -> some View {
        HStack {
            Text(title).font(.karo(.title3)).foregroundColor(.murekkep)
            Spacer()
            Text(count).font(.karo(.subheadline)).monospacedDigit().foregroundColor(.soluk)
        }
        .padding(.top, 8)
    }

    private func newRow(_ pack: PackInfo) -> some View {
        // Bilinmeyen simge adı boş görünmesin.
        let symbol = pack.symbol.flatMap { UIImage(systemName: $0) == nil ? nil : $0 } ?? "book.fill"
        let palette = GameMode.allCases[abs(pack.id.utf8.reduce(0) { $0 &* 31 &+ Int($1) }) % GameMode.allCases.count].palette
        return HStack(spacing: 14) {
            Image(systemName: symbol).font(.title3.weight(.heavy)).foregroundColor(.white)
                .frame(width: 50, height: 50).background(palette.gradient, in: Layout.shape(15))
            VStack(alignment: .leading, spacing: 2) {
                Text(pack.title).font(.karo(.headline)).foregroundColor(.murekkep)
                Text(pack.summary).font(.footnote).foregroundColor(.soluk).fixedSize(horizontal: false, vertical: true)
                if let items = pack.items { Text("\(items) içerik").font(.caption.weight(.bold)).foregroundColor(.soluk) }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button { model.install([pack]) } label: { Image(systemName: "arrow.down").font(.headline.weight(.black)) }
                .buttonStyle(DepthButtonStyle(corner: 14, minHeight: 42))
                .frame(width: 52)
                .disabled(model.isBusy)
                .opacity(model.isBusy ? 0.5 : 1)
                .accessibilityLabel("\(pack.title) paketini indir")
                .accessibilityIdentifier("indir-\(pack.id)")
        }
        .panel(padding: 14)
    }

    private func installedRow(_ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill").font(.title3).foregroundColor(.dogru)
            Text(title).font(.body.weight(.semibold)).foregroundColor(.murekkep)
            Spacer(minLength: 8)
            Text(detail).font(.footnote).foregroundColor(.soluk).multilineTextAlignment(.trailing)
        }
        .panel(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
