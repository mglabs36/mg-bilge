import BilgeCore
import SwiftUI

struct QuestsView: View {
    @EnvironmentObject private var app: AppModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(app.progress.quests?.quests ?? []) { quest in
                        ProgressRow(symbol: quest.isDone ? "checkmark.circle.fill" : "circle", title: quest.title, detail: nil,
                                    value: quest.progress, target: quest.target, reward: quest.reward, isDone: quest.isDone)
                    }
                } header: { Text("Bugün") } footer: { Text("Görevler her gece yarısı yenilenir. Ödül, görev bitince kendiliğinden eklenir.") }
                Section("Başarımlar (\(app.progress.achievements.count) / \(Achievement.all.count))") {
                    ForEach(Achievement.all) { a in
                        let isDone = app.progress.achievements[a.id] != nil
                        ProgressRow(symbol: a.symbol, title: a.title, detail: a.detail, value: a.progress(in: app.progress),
                                    target: a.target, reward: a.reward, isDone: isDone)
                    }
                }
            }
            .bilgeList(title: "Görevler")
        }
    }
}

private struct ProgressRow: View {
    let symbol: String
    let title: String
    let detail: String?
    let value: Int
    let target: Int
    let reward: Int
    let isDone: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundColor(isDone ? .turkuaz : .soluk).frame(width: 30)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.karo(.headline)).foregroundColor(.murekkep)
                if let detail { Text(detail).font(.subheadline).foregroundColor(.soluk) }
                if isDone { Text("Tamamlandı").font(.footnote.weight(.semibold)).foregroundColor(.turkuaz) } else {
                    Bar(fraction: Double(value) / Double(target))
                    Text("\(value) / \(target)").font(.footnote).monospacedDigit().foregroundColor(.soluk)
                }
            }
            Label("\(reward)", systemImage: "leaf.fill").font(.karo(.footnote)).foregroundColor(isDone ? .soluk : .murekkep)
                .accessibilityLabel("Ödül \(reward) tüy")
        }
        .padding(.vertical, 6)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 44 }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Listelerin ortak görünümü.
    func bilgeList(title: String) -> some View {
        scrollContentBackground(.hidden)
            .background(Color.zemin.ignoresSafeArea())
            .navigationTitle(title)
    }
}
