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
            LetterWheel(model: model)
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

/// Kaydırarak ya da dokunarak harf seçilen çember.
private struct LetterWheel: View {
    @ObservedObject var model: WheelViewModel
    @State private var finger: CGPoint?
    @State private var isDragging = false

    private static let space = "cember"

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let tile = side * (model.letters.count > 6 ? 0.215 : 0.235)
            let radius = side / 2 - tile / 2 - 8
            ZStack {
                Circle().fill(.white.opacity(0.14)).overlay(Circle().strokeBorder(.white.opacity(0.22), lineWidth: 2))
                    .frame(width: side, height: side).position(center)
                path(center: center, radius: radius)
                    .stroke(Color.kehribar, style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
                ForEach(Array(model.order.enumerated()), id: \.element) { slot, index in
                    letter(index, size: tile).position(point(slot, center: center, radius: radius))
                }
                Button(action: model.shuffle) {
                    Image(systemName: "shuffle").font(.title3.weight(.bold)).foregroundColor(.white).frame(width: 56, height: 56)
                }
                .position(center)
                .accessibilityLabel("Harfleri karıştır")
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: model.order)
            .contentShape(Rectangle())
            .coordinateSpace(name: Self.space)
            .gesture(drag(center: center, radius: radius, tile: tile))
        }
    }

    private func letter(_ index: Int, size: CGFloat) -> some View {
        let isSelected = model.selection.contains(index)
        return Text(Turkish.upper(model.letters[index]))
            .font(.system(size: size * 0.54, weight: .black, design: .rounded))
            .foregroundColor(isSelected ? .kehribarUstu : Color(hex: 0x0B3130))
            .frame(width: size, height: size)
            .background(isSelected ? Color.kehribar : Color(hex: 0xFFFBF0), in: Circle())
            .background(Circle().fill(isSelected ? Color.kehribarAlt : Color(hex: 0xD9C7A0)).offset(y: 5))
            .scaleEffect(isSelected ? 1.14 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: isSelected)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Turkish.upper(model.letters[index]))
            .accessibilityIdentifier("harf-\(index)")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { model.tap(index) }
    }

    private func point(_ slot: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let offset = Layout.circleOffset(slot: slot, count: model.order.count, radius: radius)
        return CGPoint(x: center.x + offset.width, y: center.y + offset.height)
    }

    private func path(center: CGPoint, radius: CGFloat) -> Path {
        Path { path in
            let points = model.selection.compactMap { index in model.order.firstIndex(of: index) }.map { point($0, center: center, radius: radius) }
            guard let first = points.first else { return }
            path.move(to: first)
            points.dropFirst().forEach { path.addLine(to: $0) }
            if isDragging, let finger { path.addLine(to: finger) }
        }
    }

    private func drag(center: CGPoint, radius: CGFloat, tile: CGFloat) -> some Gesture {
        func hit(_ p: CGPoint) -> Int? {
            model.order.enumerated().first { slot, _ in
                let c = point(slot, center: center, radius: radius)
                return hypot(c.x - p.x, c.y - p.y) < tile * 0.55
            }?.element
        }
        return DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .onChanged { value in
                let moved = hypot(value.translation.width, value.translation.height) > tile * 0.4
                if moved, !isDragging, let start = hit(value.startLocation) {
                    // Kaydırma başladı: dokunarak seçilenler bırakılır, yeni kelime başlar.
                    model.clear()
                    model.extend(to: start)
                    isDragging = true
                }
                guard isDragging else { return }
                finger = value.location
                if let index = hit(value.location), model.selection.last != index { model.extend(to: index) }
            }
            .onEnded { value in
                if isDragging { model.submit() } else if let index = hit(value.startLocation) { model.tap(index) }
                isDragging = false
                finger = nil
            }
    }
}
