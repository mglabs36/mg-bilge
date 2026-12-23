import BilgeCore
import SwiftUI

struct SearchView: View {
    @StateObject private var model: SearchViewModel
    @EnvironmentObject private var app: AppModel

    init(app: AppModel) { _model = StateObject(wrappedValue: SearchViewModel(app: app)) }

    var body: some View {
        GameScaffold(mode: .search, title: model.game.map { "\($0.found.count) / \($0.words.count)" } ?? GameMode.search.title,
                     hasProgress: model.hasProgress,
                     hint: model.game == nil ? nil : .init(cost: HintCost.searchWord, title: "Bir kelimeyi göster", action: model.hint),
                     reward: model.reward, resultDelay: 1, learned: model.game?.words ?? [], replayTitle: "Yeni av", replay: model.start) {
            if let game = model.game { board(game) } else {
                StartPanel(mode: .search, start: model.start) {
                    TopicPicker(topics: app.installed, selection: $model.topicID)
                    DifficultyPicker(level: $model.level)
                }
            }
        }
    }

    private func board(_ game: SearchGame) -> some View {
        VStack(spacing: 14) {
            LetterGrid(game: game, select: model.select).shake(on: model.shakes).padding(.horizontal, 12)
            chips(game).padding(.horizontal, 16)
            ScrollView {
                if let last = model.last {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Spelling.display(last.word)).font(.sozluk(.title3).weight(.bold)).foregroundColor(.murekkep)
                        Text(last.text).font(.sozluk(.body)).foregroundColor(.murekkep)
                    }
                    .panel(padding: 14, color: GameMode.search.palette.surface)
                    .id(last.word)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("av-anlam")
                }
            }
            .padding(.horizontal, 16)
        }
        .readableWidth()
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: model.last?.word)
    }

    private func chips(_ game: SearchGame) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(game.words, id: \.self) { word in
                let color = game.found[word] == nil ? nil : LetterGrid.color(of: word, in: game)
                Text(Turkish.upper(word)).font(.karo(.subheadline)).strikethrough(color != nil).lineLimit(1).minimumScaleFactor(0.6)
                    .foregroundColor(color == nil ? .white : .cini)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(color ?? .black.opacity(0.3), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.cini, lineWidth: 2))
                    .accessibilityLabel(word)
                    .accessibilityValue(color == nil ? "" : "bulundu")
                    .accessibilityIdentifier("av-\(word)")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

/// Kaydırarak ya da ilk ve son harfe dokunarak kelime seçilen tablo.
private struct LetterGrid: View {
    let game: SearchGame
    let select: (SearchGame.Cell, SearchGame.Cell) -> Void

    @State private var start: SearchGame.Cell?
    @State private var end: SearchGame.Cell?
    /// Dokunarak seçimde bekleyen ilk harf.
    @State private var anchor: SearchGame.Cell?

    private static let colors: [UInt32] = [0xFFC94D, 0x7FD8C8, 0xFF9E80, 0xB9A3F5, 0x9BD770, 0x8EC5FF]

    static func color(of word: String, in game: SearchGame) -> Color {
        Color(hex: colors[(game.words.firstIndex(of: word) ?? 0) % colors.count])
    }

    var body: some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(SearchGame.size)
            ZStack(alignment: .topLeading) {
                Layout.shape(22).fill(Color(hex: 0xFFF6DF))
                ForEach(game.words.filter { game.found[$0] != nil }, id: \.self) { word in
                    if let cells = game.found[word] { stroke(cells, cell).fill(Self.color(of: word, in: game)).transition(.opacity) }
                }
                if let start { stroke(SearchGame.line(from: start, to: end ?? start), cell).fill(Color.kehribar.opacity(0.75)) }
                if let anchor { stroke([anchor], cell).stroke(Color.cini, lineWidth: 3) }
                ForEach(0..<SearchGame.size, id: \.self) { row in
                    ForEach(0..<SearchGame.size, id: \.self) { column in
                        Text(Turkish.upper(game.grid[row][column]))
                            .font(.system(size: cell * 0.56, weight: .heavy, design: .rounded)).foregroundColor(.cini)
                            .frame(width: cell, height: cell)
                            .offset(x: CGFloat(column) * cell, y: CGFloat(row) * cell)
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { tap(SearchGame.Cell(row, column)) }
                            .accessibilityIdentifier("hucre-\(row)-\(column)")
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        start = locate(value.startLocation, cell)
                        end = locate(value.location, cell)
                    }
                    .onEnded { value in
                        let a = locate(value.startLocation, cell), b = locate(value.location, cell)
                        start = nil
                        end = nil
                        if a == b { tap(a) } else { anchor = nil; select(a, b) }
                    }
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .ink(22)
        .background(Layout.shape(22).fill(GameMode.search.palette.depth).offset(y: 6))
        .animation(.easeOut(duration: 0.25), value: game.found.count)
    }

    private func tap(_ cell: SearchGame.Cell) {
        guard let first = anchor else { anchor = cell; return }
        anchor = nil
        select(first, cell)
    }

    private func locate(_ point: CGPoint, _ cell: CGFloat) -> SearchGame.Cell {
        func clamp(_ v: CGFloat) -> Int { max(0, min(SearchGame.size - 1, Int(v / max(1, cell)))) }
        return SearchGame.Cell(clamp(point.y), clamp(point.x))
    }

    /// Hücrelerin üstünden geçen yuvarlak uçlu bant.
    private func stroke(_ cells: [SearchGame.Cell], _ cell: CGFloat) -> Path {
        func center(_ c: SearchGame.Cell) -> CGPoint { CGPoint(x: (CGFloat(c.column) + 0.5) * cell, y: (CGFloat(c.row) + 0.5) * cell) }
        guard let first = cells.first, let last = cells.last else { return Path() }
        var line = Path()
        line.move(to: center(first))
        let to = center(last)
        // Tek hücrede de yuvarlak görünsün.
        line.addLine(to: first == last ? CGPoint(x: to.x + 0.1, y: to.y) : to)
        return line.strokedPath(StrokeStyle(lineWidth: cell * 0.82, lineCap: .round))
    }
}
