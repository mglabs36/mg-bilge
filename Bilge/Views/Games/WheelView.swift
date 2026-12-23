import BilgeCore
import SwiftUI

struct WheelView: View {
    @StateObject private var model: WheelViewModel

    init(app: AppModel) { _model = StateObject(wrappedValue: WheelViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .wheel, title: model.game.map { "Bölüm \($0.puzzle.level)" } ?? GameMode.wheel.title,
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.revealLetter, title: "Harf aç", action: model.hint),
                     reward: model.reward, resultDelay: 1.0, learned: model.game?.puzzle.targets ?? [],
                     replayTitle: "Sonraki bölüm", replay: model.start) {
            if let game = model.game { board(game) } else {
                EmptyState(text: "Bu bölüm hazırlanamadı. Ayarlar'dan kelime paketlerini güncellemeyi dene.")
            }
        }
    }

    private func board(_ game: WheelGame) -> some View {
        VStack(spacing: 12) {
            ScrollView {
                TargetGrid(game: game).padding(.horizontal, 20).padding(.top, 8)
            }
            if !game.bonusFound.isEmpty {
                Text("\(game.bonusFound.count) bonus kelime").font(.footnote.weight(.bold)).foregroundColor(.kehribar)
            }
            wordRow
            LetterWheel(letters: model.letters, order: model.order, selection: model.selection, extend: model.extend(to:), tap: model.tap(_:),
                        clear: model.clear, submit: model.submit, shuffle: model.shuffle)
                .frame(maxWidth: 340, maxHeight: 300)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
        .readableWidth()
    }

    private var wordRow: some View {
        HStack(spacing: 12) {
            Button(action: model.clear) { Image(systemName: "delete.left").frame(width: 48, height: 48) }
                .accessibilityLabel("Temizle")
                .disabled(model.selection.isEmpty)
            Text(model.word.isEmpty ? "Harfleri birleştir" : Turkish.upper(model.word))
                .font(model.word.isEmpty ? .body : .karo(.title))
                .foregroundColor(.white.opacity(model.word.isEmpty ? 0.85 : 1))
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.black.opacity(0.24), in: Capsule())
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: model.word)
                .shake(on: model.shakes)
                .accessibilityIdentifier("secilen-kelime")
            Button(action: model.submit) { Image(systemName: "checkmark").frame(width: 48, height: 48) }
                .accessibilityLabel("Kelimeyi gönder")
                .accessibilityIdentifier("gonder")
                .disabled(model.selection.isEmpty)
        }
        .font(.title3.weight(.heavy))
        .foregroundColor(.white)
        .buttonStyle(CardButtonStyle())
        .padding(.horizontal, 16)
    }
}

/// Bulunacak kelimelerin kutuları; aynı uzunluktakiler yan yana dizilir.
private struct TargetGrid: View {
    let game: WheelGame

    private var groups: [(length: Int, words: [String])] {
        Dictionary(grouping: game.puzzle.targets, by: \.count).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        VStack(spacing: 14) {
            ForEach(groups, id: \.length) { group in
                let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: group.length <= 4 ? 2 : 1)
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(group.words, id: \.self) { row($0) }
                }
            }
        }
    }

    private func row(_ word: String) -> some View {
        let isFound = game.found.contains(word)
        return HStack(spacing: 4) {
            ForEach(Array(word.enumerated()), id: \.offset) { i, letter in
                let isOpen = game.isOpen(word, at: i)
                Text(isOpen ? Turkish.upper(letter) : " ")
                    .font(.karo(.headline))
                    .foregroundColor(isFound ? .kehribarUstu : .white)
                    .frame(width: 34, height: 38)
                    .background(isFound ? Color.kehribar : Color.black.opacity(0.22), in: Layout.shape(10))
                    .background(Layout.shape(10).fill(isFound ? Color.kehribarAlt : Color.clear).offset(y: 3))
                    .overlay(Layout.shape(10).strokeBorder(.white.opacity(isFound ? 0 : 0.35), lineWidth: 1.5))
                    .rotation3DEffect(.degrees(isFound ? 360 : 0), axis: (x: 1, y: 0, z: 0))
                    .scaleEffect(isFound ? 1 : 0.94)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(Double(i) * 0.07), value: isFound)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isFound ? word : "\(word.count) harfli, bulunmadı")
    }
}
