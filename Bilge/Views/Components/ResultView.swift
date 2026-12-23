import BilgeCore
import SwiftUI

struct ResultView: View {
    let mode: GameMode
    let reward: RewardSummary
    /// Başlığın altındaki tek satır (gizli kelime gibi).
    let note: String?
    /// Turda geçen kelimeler; tanımı bilinenler anlamıyla gösterilir.
    let learned: [String]
    let share: String?
    let replayTitle: String
    let replay: () -> Void
    let close: () -> Void

    @EnvironmentObject private var app: AppModel
    @State private var shownPoints: Double = 0

    private var meanings: [Meaning] { Array(learned.compactMap { app.bank?.meaning(of: $0) }.prefix(8)) }
    private var achievements: [Achievement] { Achievement.all.filter { reward.newAchievements.contains($0.id) } }
    private var headline: String {
        if reward.leveledUp { return "Seviye \(reward.levelAfter)!" }
        if reward.perfect { return "Kusursuz!" }
        return reward.won ? "Harika!" : "Bir daha dene"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 2) {
                    MascotView(mood: reward.won ? .happy : .sad, size: 190).padding(.top, 20)
                    Text(headline).font(.system(size: 38, weight: .black, design: .rounded)).foregroundColor(.white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    if let note { Text(note).font(.karo(.title3)).foregroundColor(.white.opacity(0.92)).accessibilityIdentifier("cevap") }
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        CountingText(value: shownPoints, prefix: "+").font(.system(size: 54, weight: .black, design: .rounded))
                        Text(reward.isBestScore ? "puan, yeni rekor" : "puan").font(.karo(.title3))
                    }
                    .foregroundColor(.kehribar)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(reward.xp) puan kazandın")
                    .accessibilityIdentifier("sonuc-puan")
                }
                .entrance(0)

                if let share {
                    ShareLink(item: share) { Label("Sonucu paylaş", systemImage: "square.and.arrow.up") }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("paylas")
                        .entrance(1)
                }

                VStack(alignment: .leading, spacing: 14) {
                    LevelBar(level: app.progress.level)
                    if reward.feathers > 0 { row("leaf.fill", "\(reward.feathers) tüy kazandın", .kehribarAlt) }
                    ForEach(reward.completedQuests) { row("checkmark.circle.fill", "Görev tamam: \($0.title)", .dogru) }
                    ForEach(achievements) { row($0.symbol, "Başarım: \($0.title)", .mercan) }
                }
                .panel(color: mode.palette.surface)
                .entrance(2)

                if !meanings.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Bu turdan kelimeler").font(.karo(.headline)).foregroundColor(.murekkep)
                        ForEach(meanings, id: \.word) { m in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 2) {
                                    (Text(Spelling.display(m.word)).font(.sozluk(.headline)) + Text("  \(Turkish.lower(m.category.title))").font(.sozluk(.subheadline)).italic())
                                        .foregroundColor(.murekkep)
                                    Text(m.text).font(.subheadline).foregroundColor(.soluk)
                                }
                                .accessibilityElement(children: .combine)
                                Spacer(minLength: 0)
                                NoteButton(meaning: m)
                            }
                        }
                    }
                    .panel(color: mode.palette.surface)
                    .entrance(3)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                Button("Kapat", action: close).buttonStyle(SecondaryButtonStyle()).accessibilityIdentifier("sonuc-kapat")
                Button(replayTitle, action: replay).buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("sonuc-yeniden")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .readableWidth()
        }
        .onAppear { withAnimation(.easeOut(duration: 1.1).delay(0.25)) { shownPoints = Double(reward.xp) } }
    }

    private func row(_ symbol: String, _ text: String, _ tint: Color) -> some View {
        Label { Text(text).foregroundColor(.murekkep) } icon: { Image(systemName: symbol).foregroundColor(tint) }
            .font(.subheadline.weight(.bold))
    }
}

/// Kelimeyi deftere ekler.
struct NoteButton: View {
    let meaning: Meaning
    @EnvironmentObject private var app: AppModel

    var body: some View {
        let isSaved = app.progress.notebook.contains(meaning)
        Button {
            app.addToNotebook(meaning)
            app.feedback.play(.tap)
        } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark").font(.title3.weight(.bold)).foregroundColor(isSaved ? .kehribarAlt : .soluk).frame(width: 44, height: 44)
        }
        .disabled(isSaved)
        .accessibilityLabel(isSaved ? "Defterinde" : "Deftere ekle")
        .accessibilityIdentifier("deftere-ekle")
    }
}
