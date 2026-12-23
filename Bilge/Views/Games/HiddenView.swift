import BilgeCore
import SwiftUI

struct HiddenView: View {
    @StateObject private var model: HiddenViewModel

    init(app: AppModel) { _model = StateObject(wrappedValue: HiddenViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .hidden, title: model.game?.isDaily == false ? "Alıştırma" : "Günün Kelimesi",
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.revealLetter, title: "Doğru yerde bir harf aç", action: model.hint),
                     reward: model.reward, learned: model.game.map { [$0.answer] } ?? [],
                     replayTitle: "Alıştırma yap", replay: model.startPractice) {
            if let game = model.game { board(game) } else {
                EmptyState(text: "Kelime hazırlanamadı. Ayarlar'dan kelime paketlerini güncellemeyi dene.")
            }
        }
        .overlay(alignment: .top) { answerBanner }
    }

    /// Tur bitince gizli kelimeyi başlığın altında söyler.
    @ViewBuilder private var answerBanner: some View {
        if model.reward != nil, let game = model.game {
            Text("\(game.isWon ? "Bildin" : "Kelime şuydu"): \(Turkish.upper(game.answer))")
                .font(.karo(.headline))
                .foregroundColor(game.isWon ? .turkuaz : .mercan)
                .padding(.top, 58)
                .accessibilityIdentifier("cevap")
        }
    }

    private func board(_ game: HiddenGame) -> some View {
        VStack(spacing: 16) {
            GeometryReader { geo in
                let size = min(62, (geo.size.height - 30) / 6, (geo.size.width - 40) / 5)
                VStack(spacing: 6) {
                    ForEach(0..<HiddenGame.maxGuesses, id: \.self) { row in
                        HStack(spacing: 6) {
                            ForEach(0..<HiddenGame.length, id: \.self) { cell($0, row: row, game: game, size: size) }
                        }
                        .shake(on: row == game.guesses.count ? model.shakes : 0)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 20)
            TurkishKeyboard(marks: game.keyboard, canSubmit: model.typed.count == HiddenGame.length,
                            type: model.type, delete: model.deleteLast, submit: model.submit)
        }
        .padding(.bottom, 8)
        .readableWidth()
    }

    @ViewBuilder private func cell(_ column: Int, row: Int, game: HiddenGame, size: CGFloat) -> some View {
        if row < game.guesses.count {
            let guess = game.guesses[row]
            MarkTile(text: Turkish.upper(Array(guess)[column]), mark: game.marks(for: guess)[column], size: size)
        } else if row == game.guesses.count {
            let typed = Array(model.typed)
            let isHint = column >= typed.count && game.hints.contains(column)
            MarkTile(text: column < typed.count ? Turkish.upper(typed[column]) : isHint ? Turkish.upper(Array(game.answer)[column]) : "",
                     mark: nil, size: size, isFaded: isHint)
        } else {
            MarkTile(text: "", mark: nil, size: size)
        }
    }
}

/// İşaretli harf karosu. Renk körlüğü için işaretler biçimle de ayrılır.
struct MarkTile: View {
    let text: String
    let mark: LetterMark?
    let size: CGFloat
    var isFaded = false

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.52, weight: .bold, design: .rounded))
            .foregroundColor(mark.foreground)
            .opacity(isFaded ? 0.45 : 1)
            .frame(width: size, height: size)
            .background(mark.background, in: shape)
            .overlay {
                switch mark {
                case .none: shape.strokeBorder(text.isEmpty ? Color.cizgi : Color.soluk, lineWidth: 1.5)
                case .present: shape.inset(by: 3).strokeBorder(Color.kehribarUstu, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                default: EmptyView()
                }
            }
            .animation(.easeOut(duration: 0.25), value: mark)
            .accessibilityElement()
            .accessibilityLabel(text.isEmpty ? "boş" : [text, mark.spoken].compactMap { $0 }.joined(separator: ", "))
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size * 0.2, style: .continuous) }
}

extension Optional where Wrapped == LetterMark {
    var background: Color {
        switch self {
        case .none: return .yuzey
        case .correct: return .turkuaz
        case .present: return .kehribar
        case .absent: return .pasif
        }
    }

    var foreground: Color {
        switch self {
        case .none: return .murekkep
        case .correct: return .turkuazUstu
        case .present: return .kehribarUstu
        case .absent: return .white
        }
    }

    var spoken: String? {
        switch self {
        case .none: return nil
        case .correct: return "doğru yerde"
        case .present: return "başka yerde"
        case .absent: return "yok"
        }
    }
}

private struct TurkishKeyboard: View {
    let marks: [Character: LetterMark]
    let canSubmit: Bool
    let type: (Character) -> Void
    let delete: () -> Void
    let submit: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(Turkish.keyboardRows.enumerated()), id: \.offset) { i, row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key($0) }
                    if i == Turkish.keyboardRows.count - 1 {
                        Button(action: delete) {
                            Image(systemName: "delete.left").font(.body.weight(.semibold)).foregroundColor(.murekkep)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Color.cizgi, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .accessibilityLabel("Sil")
                    }
                }
            }
            Button("Tahmin et", action: submit)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canSubmit)
                .accessibilityIdentifier("tahmin")
                .padding(.top, 4)
        }
        .padding(.horizontal, 6)
    }

    private func key(_ letter: Character) -> some View {
        let mark = marks[letter]
        return Button { type(letter) } label: {
            Text(Turkish.upper(letter))
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundColor(mark.foreground)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(mark.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel([Turkish.upper(letter), mark.spoken].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("tus-\(letter)")
    }
}
