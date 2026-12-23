import BilgeCore
import SwiftUI

struct HiddenView: View {
    @StateObject private var model: HiddenViewModel

    init(app: AppModel) { _model = StateObject(wrappedValue: HiddenViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .hidden, title: model.game?.isDaily == false ? "Alıştırma" : "Günün Kelimesi",
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.revealLetter, title: "Doğru yerde bir harf aç", action: model.hint),
                     reward: model.reward, resultDelay: 1.7, resultNote: note, learned: model.game.map { [$0.answer] } ?? [],
                     share: model.shareText, replayTitle: "Alıştırma yap", replay: model.startPractice) {
            if let game = model.game { board(game) } else {
                EmptyState(text: "Kelime hazırlanamadı. Ayarlar'dan kelime paketlerini güncellemeyi dene.")
            }
        }
    }

    /// Tur bitince gizli kelimeyi söyler.
    private var note: String? { model.game.map { "\($0.isWon ? "Bildin" : "Kelime şuydu"): \(Turkish.upper(Spelling.display($0.answer)))" } }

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
            MarkTile(text: Turkish.upper(Array(guess)[column]), mark: game.marks(for: guess)[column], size: size, flipDelay: Double(column) * 0.18)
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
    /// Verilirse karo bu kadar bekleyip dönerek rengini gösterir.
    var flipDelay: Double?
    @State private var angle: Double = 0
    @State private var isRevealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shown: LetterMark? { flipDelay == nil || isRevealed ? mark : nil }

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.54, weight: .black, design: .rounded))
            .foregroundColor(shown == nil ? .white : shown.foreground)
            .opacity(isFaded ? 0.45 : 1)
            .frame(width: size, height: size)
            .background(shown == nil ? Color.white.opacity(text.isEmpty ? 0.1 : 0.24) : shown.background, in: shape)
            .overlay {
                switch shown {
                case .none: shape.strokeBorder(.white.opacity(text.isEmpty ? 0.3 : 0.75), lineWidth: 2)
                case .present: shape.inset(by: 3).strokeBorder(Color.kehribarUstu, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                default: EmptyView()
                }
            }
            .rotation3DEffect(.degrees(angle), axis: (x: 1, y: 0, z: 0), perspective: 0.4)
            .scaleEffect(text.isEmpty || mark != nil ? 1 : 1.04)
            .animation(.spring(response: 0.2, dampingFraction: 0.5), value: text)
            .onAppear(perform: flip)
            .accessibilityElement()
            .accessibilityLabel(text.isEmpty ? "boş" : [text, mark.spoken].compactMap { $0 }.joined(separator: ", "))
    }

    private var shape: RoundedRectangle { Layout.shape(size * 0.22) }

    /// Karo yarıya kadar döner, görünmediği anda rengi değişir, sonra geri döner.
    private func flip() {
        guard let flipDelay, mark != nil, !isRevealed else { return }
        guard !reduceMotion else { isRevealed = true; return }
        withAnimation(.easeIn(duration: 0.16).delay(flipDelay)) { angle = 90 }
        DispatchQueue.main.asyncAfter(deadline: .now() + flipDelay + 0.17) {
            isRevealed = true
            angle = -90
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { angle = 0 }
        }
    }
}

extension Optional where Wrapped == LetterMark {
    var background: Color {
        switch self {
        case .none: return Color(hex: 0xFFFBF0)
        case .correct: return Color(hex: 0x16834A)
        case .present: return .kehribar
        case .absent: return .black.opacity(0.42)
        }
    }

    var foreground: Color {
        switch self {
        case .none: return Color(hex: 0x14224F)
        case .correct: return .white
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
                            Image(systemName: "delete.left").font(.body.weight(.bold)).foregroundColor(Color(hex: 0x14224F))
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Color(hex: 0xC9D6F2), in: Layout.shape(10))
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
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundColor(mark.foreground)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(mark.background, in: Layout.shape(10))
        }
        .buttonStyle(CardButtonStyle())
        .animation(.easeInOut(duration: 0.3).delay(0.9), value: mark)
        .accessibilityLabel([Turkish.upper(letter), mark.spoken].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("tus-\(letter)")
    }
}
