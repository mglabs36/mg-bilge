import BilgeCore
import SwiftUI

struct MatchView: View {
    @StateObject private var model: MatchViewModel

    init(app: AppModel) { _model = StateObject(wrappedValue: MatchViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .match, title: model.game?.relation.rawValue ?? GameMode.match.title, hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.matchPair, title: "Bir çifti eşleştir", action: model.hint),
                     reward: model.reward, resultDelay: 0.8, learned: model.game.map { $0.left + $0.right } ?? [],
                     replayTitle: "Yeni tur", replay: model.start) {
            if let game = model.game { board(game) } else {
                StartPanel(mode: .match, start: model.start) {
                    ChoiceRow(title: "Ne eşleştirilsin?", choices: MatchGame.Relation.allCases.map { ($0, $0.rawValue) }, selection: $model.relation)
                }
            }
        }
    }

    private func board(_ game: MatchGame) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(alignment: .top, spacing: 14) {
                    column(game.left, side: "sol", game: game, action: model.chooseLeft)
                    column(game.right, side: "sag", game: game, action: model.chooseRight)
                }
                Text(game.mistakes == 0 ? "Hatasız gidiyorsun" : "\(game.mistakes) hata")
                    .font(.subheadline.weight(.bold)).foregroundColor(.white)
            }
            .padding(20)
            .readableWidth()
        }
    }

    private func column(_ words: [String], side: String, game: MatchGame, action: @escaping (String) -> Void) -> some View {
        VStack(spacing: 11) {
            ForEach(Array(words.enumerated()), id: \.element) { i, word in
                let isMatched = game.isMatched(word), isSelected = model.selected == word, isWrong = model.wrong == word
                Button { action(word) } label: {
                    Text(Spelling.display(word)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                }
                .buttonStyle(DepthButtonStyle(face: isMatched ? Color(hex: 0x1F6B3A) : isSelected ? Color(hex: 0x2B2625) : isWrong ? Color(hex: 0xC4161C) : GameMode.match.palette.surface,
                                              edge: isMatched ? Color(hex: 0x0F3F20) : isSelected ? .cini : isWrong ? Color(hex: 0x7A1F2B) : GameMode.match.palette.surfaceEdge,
                                              text: isMatched || isWrong ? .white : isSelected ? .kehribarUstu : .murekkep, minHeight: 62))
                .allowsHitTesting(!isMatched)
                .scaleEffect(isSelected ? 1.05 : isMatched ? 0.95 : 1)
                .shake(on: isWrong ? game.mistakes : 0)
                .animation(.spring(response: 0.3, dampingFraction: 0.55), value: isMatched)
                .animation(.spring(response: 0.25, dampingFraction: 0.55), value: isSelected)
                .entrance(i)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityValue(isMatched ? "eşleşti" : "")
                .accessibilityIdentifier("\(side)-\(word)")
            }
        }
    }
}
