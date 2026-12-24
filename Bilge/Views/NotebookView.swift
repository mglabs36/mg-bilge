import BilgeCore
import SwiftUI

/// Bilinemeyen ve eklenen kelimeler; zamanı gelince yeniden sorulur.
struct NotebookView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isReviewing = false

    private var cards: [NoteCard] { app.progress.notebook.sorted }

    var body: some View {
        NavigationStack {
            Group { if cards.isEmpty { empty } else { list } }
                .background(Color.zemin.ignoresSafeArea())
                .navigationTitle("Defterim")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() }.accessibilityIdentifier("defter-kapat") } }
        }
        .toasts()
        .fullScreenCover(isPresented: $isReviewing) { QuizView(app: app, isReview: true).preferredColorScheme(app.settings.theme.colorScheme) }
    }

    private var empty: some View {
        ScrollView {
            VStack(spacing: 14) {
                MascotView(size: 180)
                Text("Defterin henüz boş").font(.karo(.title2)).foregroundColor(.zeminUstu)
                Text("Yanlış yanıtladığın sorular buraya kendiliğinden yazılır. Tur sonunda gördüğün kelimeleri de yer imine dokunup ekleyebilirsin. Bilge onları birkaç gün sonra yeniden sorar.")
                    .foregroundColor(.zeminSoluk).multilineTextAlignment(.center)
            }
            .padding(28)
            .readableWidth()
        }
    }

    private var list: some View {
        let due = app.dueCards.count
        return List {
            VStack(alignment: .leading, spacing: 12) {
                Text(due > 0 ? "\(due) kart seni bekliyor" : "Bugünlük tekrar yok").font(.karo(.title3)).foregroundColor(.murekkep)
                Text("\(app.progress.notebook.learned) öğrenildi, \(cards.count - app.progress.notebook.learned) çalışılıyor").font(.subheadline.weight(.semibold)).foregroundColor(.soluk)
                if due > 0 { Button("Tekrara başla") { isReviewing = true }.buttonStyle(PrimaryButtonStyle()).accessibilityIdentifier("tekrar-basla") }
            }
            .padding(.vertical, 8)
            .listRowBackground(Color.yuzey)
            Section {
                ForEach(cards) { card in row(card) }
                    .onDelete { rows in rows.map { cards[$0].id }.forEach(app.removeCard) }
                    .listRowBackground(Color.yuzey)
            } footer: { Text("Bir kartı silmek için sola kaydır.") }
        }
        .scrollContentBackground(.hidden)
    }

    private func row(_ card: NoteCard) -> some View {
        let isMeaning = card.kind == .meaning
        return VStack(alignment: .leading, spacing: 5) {
            Text(Spelling.display(isMeaning ? card.answer : card.prompt)).font(.sozluk(.headline)).foregroundColor(.murekkep)
            Text(isMeaning ? card.prompt : card.kind == .idiom ? card.answer : "\(card.kind.title): \(Spelling.display(card.answer))").font(.subheadline).foregroundColor(.soluk)
            HStack(spacing: 4) {
                ForEach(0..<Notebook.intervals.count, id: \.self) { Layout.shape(12).fill($0 < card.box ? Color.dogru : .cizgi).frame(width: 22, height: 6) }
                if card.isLearned { Text("Öğrenildi").font(.caption.weight(.bold)).foregroundColor(.dogru) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(card.isLearned ? "Öğrenildi" : "\(card.box) / \(Notebook.intervals.count) tekrar")
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
