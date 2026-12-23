import BilgeCore
import SwiftUI

/// Bütün oyunların ortak sahnesi: arka plan, kapatma, tüy, ipucu, kurallar ve sonuç ekranı.
struct GameScaffold<Content: View>: View {
    struct Hint { let cost: Int; let title: String; let action: () -> Void }

    let mode: GameMode
    let title: String
    let hasProgress: Bool
    var hint: Hint?
    let reward: RewardSummary?
    /// Son hamlenin animasyonu bitsin diye sonuç bu kadar bekletilir.
    var resultDelay: Double = 0.4
    var resultNote: String?
    var learned: [String] = []
    /// Verilirse sonuç ekranında paylaşma düğmesi çıkar.
    var share: String?
    let replayTitle: String
    let replay: () -> Void
    @ViewBuilder let content: Content

    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isAskingToLeave = false
    @State private var showsRules = false
    @State private var shownReward: RewardSummary?

    var body: some View {
        VStack(spacing: 0) {
            header
            if let shownReward {
                ResultView(mode: mode, reward: shownReward, note: resultNote, learned: learned, share: share, replayTitle: replayTitle, replay: replay) { dismiss() }
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else {
                content.frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(reward == nil)
            }
        }
        .background(Backdrop(palette: mode.palette))
        .overlay { if shownReward?.won == true { Confetti().ignoresSafeArea() } }
        .toasts()
        .task(id: reward) {
            if reward != nil { try? await Task.sleep(nanoseconds: UInt64(resultDelay * 1_000_000_000)) }
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { shownReward = reward }
        }
        .confirmationDialog("Turdan çıkılsın mı?", isPresented: $isAskingToLeave, titleVisibility: .visible) {
            Button("Çık", role: .destructive) { dismiss() }
            Button("Oyna", role: .cancel) {}
        } message: { Text("Bu turda bulduklarının puanı silinir.") }
        .sheet(isPresented: $showsRules) { RulesSheet(mode: mode) }
    }

    private var header: some View {
        HStack(spacing: 2) {
            iconButton("xmark", "Kapat", "kapat") { if hasProgress { isAskingToLeave = true } else { dismiss() } }
            iconButton("questionmark", "Nasıl oynanır?", "kurallar") { showsRules = true }
            Text(title)
                .font(.karo(.headline)).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            if let hint, reward == nil {
                Button(action: hint.action) {
                    Label("\(hint.cost)", systemImage: "lightbulb.fill")
                        .font(.karo(.subheadline))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                }
                .buttonStyle(CardButtonStyle())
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
            Image(systemName: symbol).font(.body.weight(.heavy)).foregroundColor(.white).frame(width: 44, height: 44)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

struct RulesSheet: View {
    let mode: GameMode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                MascotView(size: 130)
                Text(mode.title).font(.karo(.title2)).foregroundColor(.murekkep)
                RulesList(mode: mode)
                Button("Anladım") { dismiss() }.buttonStyle(PrimaryButtonStyle())
            }
            .padding(24)
            .padding(.top, 8)
            .readableWidth()
        }
        .background(Color.yuzey.ignoresSafeArea())
        .presentationDetents([.fraction(0.7), .large])
        .presentationDragIndicator(.visible)
    }
}
