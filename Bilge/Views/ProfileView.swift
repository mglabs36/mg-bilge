import BilgeCore
import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var showsNotebook = false

    private var stats: Statistics { app.progress.stats }

    var body: some View {
        TabPage(title: "Gelişim") {
            HStack(spacing: 18) {
                LevelRing(level: app.progress.level, size: 92)
                VStack(alignment: .leading, spacing: 3) {
                    Text(app.progress.level.title).font(.karo(.title)).lineLimit(1).minimumScaleFactor(0.6)
                    Text("\(app.progress.level.xpInLevel) / \(app.progress.level.xpForNext) puan").font(.subheadline.weight(.bold)).monospacedDigit()
                    Text("Toplam \(app.progress.xp)").font(.subheadline.weight(.semibold)).opacity(0.9)
                }
                Spacer(minLength: 0)
            }
            .foregroundColor(.white)
            .padding(20)
            .background(GameMode.wheel.palette.gradient, in: Layout.shape(28)).ink(28)
            .entrance(0)

            Button { showsNotebook = true } label: {
                HStack {
                    Label("Defterim", systemImage: "book.closed.fill")
                    Spacer()
                    Text("\(app.progress.notebook.learned) öğrenildi").font(.subheadline.weight(.bold))
                    Image(systemName: "chevron.right")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .sheet(isPresented: $showsNotebook) { NotebookView().preferredColorScheme(app.settings.theme.colorScheme) }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: columns, spacing: 12) {
                tile("flame.fill", "\(app.streak) gün", "Güncel seri", Color(hex: 0xC4412E)).entrance(1)
                tile("trophy.fill", "\(app.progress.bestStreak) gün", "En uzun seri", Color(hex: 0xB45C08)).entrance(2)
                tile("text.magnifyingglass", "\(stats.wordsFound)", "Bulunan kelime", Color(hex: 0x0B7D6C)).entrance(3)
                tile("checkmark.seal.fill", "\(stats.wins) / \(stats.rounds)", "Kazanılan tur", Color(hex: 0x2B67C9)).entrance(4)
            }
            if !stats.longestWord.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("En uzun kelimen").font(.subheadline.weight(.semibold)).foregroundColor(.soluk)
                    HStack(spacing: 4) {
                        ForEach(Array(Turkish.upper(stats.longestWord).enumerated()), id: \.offset) { LetterTile(text: String($1), size: 27) }
                    }
                }
                .panel()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("En uzun kelimen \(stats.longestWord)")
            }

            Text("En yüksek puanlar").font(.karo(.title2)).foregroundColor(.murekkep).padding(.top, 8)
            VStack(spacing: 16) {
                let top = max(1, GameMode.allCases.map { stats.bestScore(of: $0) }.max() ?? 1)
                ForEach(GameMode.allCases) { mode in
                    let best = stats.bestScore(of: mode)
                    HStack(spacing: 12) {
                        Image(systemName: mode.symbol).font(.body.weight(.bold)).foregroundColor(.white)
                            .frame(width: 38, height: 38).background(mode.palette.gradient, in: Layout.shape(12)).ink(12)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(mode.title).font(.subheadline.weight(.bold)).foregroundColor(.murekkep)
                                Spacer()
                                Text(stats.rounds(of: mode) == 0 ? "Oynanmadı" : "\(best)").font(.karo(.subheadline)).monospacedDigit()
                                    .foregroundColor(stats.rounds(of: mode) == 0 ? .soluk : .murekkep)
                            }
                            Bar(fraction: Double(best) / Double(top), tint: mode.palette.top)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .panel()

            if let bank = app.bank {
                Text("Sözlüğün").font(.karo(.title2)).foregroundColor(.murekkep).padding(.top, 8)
                LazyVGrid(columns: columns, spacing: 12) {
                    tile("character.book.closed.fill", "\(bank.entries.count)", "Kelime", Color(hex: 0x0B7D6C))
                    tile("text.alignleft", "\(bank.meanings.count)", "Tanım", Color(hex: 0xC4412E))
                    tile("quote.bubble.fill", "\(bank.idioms.count)", "Deyim ve atasözü", Color(hex: 0xB45C08))
                    tile("rectangle.2.swap", "\(bank.synonyms.count + bank.antonyms.count)", "Eş ve zıt çift", Color(hex: 0x7E48BA))
                }
            }
        }
    }

    private func tile(_ symbol: String, _ value: String, _ title: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).font(.title3.weight(.heavy)).foregroundColor(.white)
                .frame(width: 40, height: 40).background(color, in: Layout.shape(13))
            Text(value).font(.karo(.title2)).monospacedDigit().foregroundColor(.murekkep).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.footnote.weight(.semibold)).foregroundColor(.soluk)
        }
        .panel(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
