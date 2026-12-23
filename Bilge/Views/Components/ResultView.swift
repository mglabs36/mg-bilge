import BilgeCore
import SwiftUI

struct ResultView: View {
    let mode: GameMode
    let reward: RewardSummary
    /// Turda geçen kelimeler; tanımı bilinenler anlamıyla gösterilir.
    let learned: [String]
    let replayTitle: String
    let replay: () -> Void
    let close: () -> Void

    @EnvironmentObject private var app: AppModel

    private var meanings: [Meaning] { learned.compactMap { app.bank?.meaning(of: $0) } }
    private var achievements: [Achievement] { Achievement.all.filter { reward.newAchievements.contains($0.id) } }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("+\(reward.xp)")
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                        .foregroundColor(.kobalt)
                        .accessibilityLabel("\(reward.xp) puan kazandın")
                        .accessibilityIdentifier("sonuc-puan")
                    Text(reward.isBestScore ? "puan, yeni rekorun" : "puan").font(.karo(.title3)).foregroundColor(.murekkep)
                }
                .padding(.top, 24)

                VStack(alignment: .leading, spacing: 14) {
                    LevelBar(level: app.progress.level)
                    if reward.leveledUp {
                        row("arrow.up.circle.fill", "Seviye \(reward.levelAfter) oldun", .turkuaz)
                    }
                    if reward.feathers > 0 { row("leaf.fill", "\(reward.feathers) tüy kazandın", .kobalt) }
                    ForEach(reward.completedQuests) { row("checkmark.circle.fill", "Görev tamam: \($0.title)", .turkuaz) }
                    ForEach(achievements) { row($0.symbol, "Başarım: \($0.title)", .mercan) }
                }
                .panel()

                if !meanings.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Bu turdan kelimeler").font(.karo(.headline)).foregroundColor(.murekkep)
                        ForEach(meanings, id: \.word) { m in
                            VStack(alignment: .leading, spacing: 2) {
                                (Text(m.word).font(.sozluk(.headline)) + Text("  \(Turkish.lower(m.category.title))").font(.sozluk(.subheadline)).italic())
                                    .foregroundColor(.murekkep)
                                Text(m.text).font(.subheadline).foregroundColor(.soluk)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .panel()
                }
            }
            .padding(20)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                Button("Kapat", action: close).buttonStyle(SecondaryButtonStyle()).accessibilityIdentifier("sonuc-kapat")
                Button(replayTitle, action: replay).buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("sonuc-yeniden")
            }
            .padding(20)
            .readableWidth()
            .background(Color.zemin)
        }
    }

    private func row(_ symbol: String, _ text: String, _ tint: Color) -> some View {
        Label { Text(text).foregroundColor(.murekkep) } icon: { Image(systemName: symbol).foregroundColor(tint) }
            .font(.subheadline.weight(.semibold))
    }
}
