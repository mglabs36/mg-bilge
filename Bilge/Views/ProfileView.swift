import BilgeCore
import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var app: AppModel

    private var stats: Statistics { app.progress.stats }

    var body: some View {
        NavigationStack {
            List {
                Section { LevelBar(level: app.progress.level).padding(.vertical, 6) }
                Section("Genel") {
                    row("Güncel seri", "\(app.streak) gün")
                    row("En uzun seri", "\(app.progress.bestStreak) gün")
                    row("Toplam puan", "\(app.progress.xp)")
                    row("Bulunan kelime", "\(stats.wordsFound)")
                    row("Kazanılan tur", "\(stats.wins) / \(stats.rounds)")
                    row("En uzun kelime", stats.longestWord.isEmpty ? "Henüz yok" : Turkish.upper(stats.longestWord))
                }
                Section("En yüksek puanlar") {
                    ForEach(GameMode.allCases) { mode in
                        row(mode.title, stats.rounds(of: mode) == 0 ? "Oynanmadı" : "\(stats.bestScore(of: mode))")
                    }
                }
                if let bank = app.bank {
                    Section("Sözlük") {
                        row("Kelime", "\(bank.entries.count)")
                        row("Tanım", "\(bank.meanings.count)")
                        row("Deyim", "\(bank.idioms.count)")
                        row("Eş ve zıt anlam çifti", "\(bank.synonyms.count + bank.antonyms.count)")
                    }
                }
            }
            .bilgeList(title: "Gelişim")
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundColor(.murekkep)
            Spacer()
            Text(value).font(.karo(.body)).monospacedDigit().foregroundColor(.kobalt)
        }
        .accessibilityElement(children: .combine)
    }
}
