import BilgeCore
import SwiftUI

/// Bütün oyunların ortak çerçevesi: kapatma, tüy, ipucu, kurallar ve sonuç ekranı.
struct GameScaffold<Content: View>: View {
    struct Hint { let cost: Int; let title: String; let action: () -> Void }

    let mode: GameMode
    let title: String
    let hasProgress: Bool
    var hint: Hint?
    let reward: RewardSummary?
    var learned: [String] = []
    let replayTitle: String
    let replay: () -> Void
    @ViewBuilder let content: Content

    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isAskingToLeave = false
    @State private var showsRules = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if let reward {
                ResultView(mode: mode, reward: reward, learned: learned, replayTitle: replayTitle, replay: replay) { dismiss() }
                    .transition(.opacity)
            } else {
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color.zemin.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.25), value: reward)
        .toasts()
        .confirmationDialog("Turdan çıkılsın mı?", isPresented: $isAskingToLeave, titleVisibility: .visible) {
            Button("Çık", role: .destructive) { dismiss() }
            Button("Oyna", role: .cancel) {}
        } message: { Text("Bu turda bulduklarının puanı silinir.") }
        .sheet(isPresented: $showsRules) { RulesSheet(mode: mode) }
    }

    private var header: some View {
        HStack(spacing: 4) {
            iconButton("xmark", "Kapat", "kapat") { hasProgress ? (isAskingToLeave = true) : dismiss() }
            iconButton("questionmark", "Nasıl oynanır?", "kurallar") { showsRules = true }
            Text(title)
                .font(.karo(.headline)).foregroundColor(.murekkep)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            if let hint, reward == nil {
                Button(action: hint.action) {
                    Label("\(hint.cost)", systemImage: "lightbulb.fill")
                        .font(.karo(.subheadline))
                        .foregroundColor(.kobalt)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                }
                .accessibilityLabel("\(hint.title), \(hint.cost) tüy")
                .accessibilityIdentifier("ipucu")
            }
            FeatherBadge(count: app.progress.feathers)
        }
        // Dar başlıkta her şey sığsın diye yazı büyütmesi burada sınırlanır; oyun alanı sınırsız büyür.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func iconButton(_ symbol: String, _ label: String, _ id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.body.weight(.bold)).foregroundColor(.murekkep).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

struct RulesSheet: View {
    let mode: GameMode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView { RulesList(mode: mode).padding(20) }
                .background(Color.zemin.ignoresSafeArea())
                .navigationTitle(mode.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Tamam") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
