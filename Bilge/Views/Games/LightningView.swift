import BilgeCore
import SwiftUI

struct LightningView: View {
    @StateObject private var model: LightningViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(app: AppModel) { _model = StateObject(wrappedValue: LightningViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .lightning, title: model.game.map { "\($0.correct) doğru" } ?? GameMode.lightning.title,
                     hasProgress: model.hasProgress, reward: model.reward, resultNote: model.game.map { "\($0.correct) doğru, \($0.missed.count) yanlış" },
                     replayTitle: "Yeni tur", replay: model.start) {
            if let game = model.game { if let claim = game.current { board(game, claim) } } else {
                StartPanel(mode: .lightning, start: model.start) { DifficultyPicker(level: $model.level) }
            }
        }
        .onChange(of: scenePhase) { model.timer.isPaused = $0 != .active }
        .onDisappear { model.timer.stop() }
    }

    private func board(_ game: LightningGame, _ claim: LightningGame.Claim) -> some View {
        VStack(spacing: 16) {
            if model.isTimed { TimerBar(timer: model.timer) }
            HStack {
                Text("\(game.score) puan").monospacedDigit()
                Spacer()
                if game.multiplier > 1 { Label("×\(game.multiplier)", systemImage: "bolt.fill").foregroundColor(.kehribar).transition(.scale) }
            }
            .font(.karo(.headline)).foregroundColor(.white)
            ScrollView {
                VStack(spacing: 14) {
                    MascotView(mood: model.last == nil ? .calm : model.last?.isRight == true ? .happy : .sad, size: 120, swings: game.correct)
                    statement(claim)
                        .frame(maxWidth: .infinity, minHeight: 150)
                        .panel(padding: 20, color: GameMode.lightning.palette.surface)
                        .id(game.index)
                        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
                        .shake(on: model.shakes)
                    if let last = model.last, !last.isRight {
                        Label(last.text, systemImage: "bookmark.fill").font(.subheadline.weight(.semibold)).foregroundColor(.white).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 6)
            }
            HStack(spacing: 14) {
                button("Yanlış", "xmark", Color(hex: 0xC4412E), Color(hex: 0x7A1F2B), id: "yanlis") { model.answer(false) }
                button("Doğru", "checkmark", Color(hex: 0x16834A), Color(hex: 0x0C5A31), id: "dogru") { model.answer(true) }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .readableWidth()
        .animation(.spring(response: 0.32, dampingFraction: 0.8), value: game.index)
    }

    private func statement(_ claim: LightningGame.Claim) -> some View {
        VStack(spacing: 8) {
            Text(Spelling.display(claim.claimed)).font(.system(.title, design: .rounded).weight(.black)).foregroundColor(.mercan)
            Text(claim.question.kind == .meaning ? "demek:" : "şunun \(claim.question.kind == .synonym ? "eş" : "zıt") anlamlısı:").font(.karo(.subheadline)).foregroundColor(.soluk)
            Text(Spelling.display(claim.question.prompt)).font(.sozluk(claim.question.kind == .meaning ? .title3 : .title).weight(.semibold)).foregroundColor(.murekkep)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("iddia")
    }

    private func button(_ title: String, _ symbol: String, _ face: Color, _ edge: Color, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: symbol).font(.karo(.title3)) }
            .buttonStyle(DepthButtonStyle(face: face, edge: edge, text: .white, minHeight: 72))
            .accessibilityIdentifier("simsek-\(id)")
    }
}
