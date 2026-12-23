import BilgeCore
import SwiftUI

struct MatchView: View {
    @StateObject private var model: MatchViewModel

    init(app: AppModel) { _model = StateObject(wrappedValue: MatchViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .match, title: model.game?.relation.rawValue ?? GameMode.match.title, hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.matchPair, title: "Bir çifti eşleştir", action: model.hint),
                     reward: model.reward, learned: model.game.map { $0.left + $0.right } ?? [],
                     replayTitle: "Yeni tur", replay: model.start) {
            if let game = model.game { board(game) } else {
                StartPanel(mode: .match, start: model.start) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ne eşleştirilsin?").font(.karo(.headline)).foregroundColor(.murekkep)
                        Picker("Ne eşleştirilsin?", selection: $model.relation) {
                            ForEach(MatchGame.Relation.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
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
                    .font(.subheadline.weight(.semibold)).foregroundColor(game.mistakes == 0 ? .soluk : .mercan)
            }
            .padding(20)
            .readableWidth()
        }
    }

    private func column(_ words: [String], side: String, game: MatchGame, action: @escaping (String) -> Void) -> some View {
        VStack(spacing: 10) {
            ForEach(words, id: \.self) { word in
                let isMatched = game.isMatched(word), isSelected = model.selected == word, isWrong = model.wrong == word
                let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                Button { action(word) } label: {
                    Text(word)
                        .font(.karo(.headline)).lineLimit(2).minimumScaleFactor(0.7)
                        .foregroundColor(isMatched ? .turkuazUstu : isSelected ? .kobaltUstu : isWrong ? .mercan : .murekkep)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(isMatched ? Color.turkuaz : isSelected ? Color.kobalt : Color.yuzey, in: shape)
                        .overlay(shape.strokeBorder(isWrong ? Color.mercan : isMatched || isSelected ? Color.clear : Color.cizgi, lineWidth: isWrong ? 2.5 : 1.5))
                }
                .buttonStyle(TileButtonStyle())
                .disabled(isMatched)
                .shake(on: isWrong ? game.mistakes : 0)
                .animation(.easeOut(duration: 0.2), value: isMatched)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityValue(isMatched ? "eşleşti" : "")
                .accessibilityIdentifier("\(side)-\(word)")
            }
        }
    }
}
