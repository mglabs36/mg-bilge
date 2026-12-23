import Foundation

/// Harf tablosunda gizli kelimeleri bulma.
public struct SearchGame: Equatable, Sendable {
    public struct Cell: Hashable, Sendable {
        public let row: Int
        public let column: Int
        public init(_ row: Int, _ column: Int) { self.row = row; self.column = column }
    }

    public static let size = 8
    public static let wordCount = 6

    public let grid: [[Character]]
    public let words: [String]
    public private(set) var found: [String: [Cell]] = [:]
    public private(set) var usedHint = false
    private let places: [String: [Cell]]

    /// Kelimeler anlamı bilinenlerden seçilir ki bulununca öğretsin. Kolayda yatay ve dikey, ortada çapraz, zorda ters yön de vardır.
    public init?(bank: WordBank, level: Difficulty, topic: ContentPack? = nil, using rng: inout some RandomNumberGenerator) {
        let own = (topic?.meanings ?? bank.meanings).filter { topic != nil || $0.level <= level }.map(\.word)
        let pool = Array(Set((own + (topic == nil ? [] : bank.meanings.map(\.word))).filter { (3...Self.size - 1).contains($0.count) && Turkish.isPlayable($0) })).sorted()
        let preferred = Set(own)
        let candidates = pool.filter(preferred.contains).shuffled(using: &rng) + pool.filter { !preferred.contains($0) }.shuffled(using: &rng)
        var steps = [(0, 1), (1, 0)]
        if level >= .medium { steps.append((1, 1)) }
        if level == .hard { steps += [(0, -1), (-1, 0), (-1, 1)] }

        for _ in 0..<20 {
            var board = [Cell: Character](), places: [String: [Cell]] = [:]
            for word in candidates where places.count < Self.wordCount {
                // Biri ötekinin içinde geçen kelimeler karışıklık yaratır.
                guard !places.keys.contains(where: { $0.contains(word) || word.contains($0) }) else { continue }
                if let cells = Self.place(word, on: board, steps: steps, using: &rng) {
                    zip(cells, word).forEach { board[$0] = $1 }
                    places[word] = cells
                }
            }
            guard places.count == Self.wordCount else { continue }
            self.places = places
            words = places.keys.sorted { ($0.count, $0) < ($1.count, $1) }
            let filler = Array("aaeeiınrlkdtmsuybozüşgç")
            grid = (0..<Self.size).map { r in (0..<Self.size).map { c in board[Cell(r, c)] ?? filler.randomElement(using: &rng)! } }
            return
        }
        return nil
    }

    private static func place(_ word: String, on board: [Cell: Character], steps: [(Int, Int)], using rng: inout some RandomNumberGenerator) -> [Cell]? {
        let letters = Array(word)
        for _ in 0..<40 {
            let step = steps.randomElement(using: &rng)!
            let start = Cell(Int.random(in: 0..<size, using: &rng), Int.random(in: 0..<size, using: &rng))
            let cells = letters.indices.map { Cell(start.row + step.0 * $0, start.column + step.1 * $0) }
            guard let last = cells.last, (0..<size).contains(last.row), (0..<size).contains(last.column) else { continue }
            if zip(cells, letters).allSatisfy({ board[$0] == nil || board[$0] == $1 }) { return cells }
        }
        return nil
    }

    public var isComplete: Bool { found.count == words.count }
    public var score: Int { found.keys.reduce(0) { $0 + $1.count * 6 } + (isComplete ? 20 : 0) + (isComplete && !usedHint ? 20 : 0) }

    /// İki hücre arasındaki doğru; yatay, dikey ya da tam çapraz değilse yalnızca başlangıç.
    public static func line(from a: Cell, to b: Cell) -> [Cell] {
        let dr = b.row - a.row, dc = b.column - a.column
        guard dr == 0 || dc == 0 || abs(dr) == abs(dc) else { return [a] }
        let n = max(abs(dr), abs(dc))
        return (0...n).map { Cell(a.row + dr.signum() * $0, a.column + dc.signum() * $0) }
    }

    /// Çizilen yolda kelime varsa bulunmuş sayar; ters yönden çizmek de geçerlidir.
    public mutating func select(from a: Cell, to b: Cell) -> String? {
        let cells = Self.line(from: a, to: b)
        let text = String(cells.map { grid[$0.row][$0.column] })
        guard let word = [text, String(text.reversed())].first(where: { words.contains($0) && found[$0] == nil }) else { return nil }
        found[word] = cells
        return word
    }

    public mutating func reveal() -> String? {
        guard let word = words.first(where: { found[$0] == nil }), let cells = places[word] else { return nil }
        found[word] = cells
        usedHint = true
        return word
    }

    public var result: GameResult {
        GameResult(mode: .search, score: score, won: isComplete, wordsFound: found.count, longestWord: found.keys.max { $0.count < $1.count } ?? "",
                   usedHint: usedHint, perfect: isComplete && !usedHint)
    }
}
