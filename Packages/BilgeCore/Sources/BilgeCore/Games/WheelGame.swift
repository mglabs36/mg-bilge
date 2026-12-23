import Foundation

public struct WheelPuzzle: Codable, Equatable, Sendable {
    public let level: Int
    public let letters: [Character]
    public let targets: [String]
    public let bonus: Set<String>

    private enum Key: String, CodingKey { case level, letters, targets, bonus }

    init(level: Int, letters: [Character], targets: [String], bonus: Set<String>) {
        self.level = level; self.letters = letters; self.targets = targets; self.bonus = bonus
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        self.init(level: try c.decode(Int.self, forKey: .level), letters: Array(try c.decode(String.self, forKey: .letters)),
                  targets: try c.decode([String].self, forKey: .targets), bonus: try c.decode(Set<String>.self, forKey: .bonus))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Key.self)
        try c.encode(level, forKey: .level)
        try c.encode(String(letters), forKey: .letters)
        try c.encode(targets, forKey: .targets)
        try c.encode(bonus, forKey: .bonus)
    }
}

/// Bölüm numarasından bulmaca üretir. Aynı içerikle aynı bölüm hep aynıdır; bölüm sayısı sınırsızdır.
public struct WheelGenerator {
    private let bank: WordBank

    public init(bank: WordBank) { self.bank = bank }

    private static let stride = 83
    public static func letterCount(level: Int) -> Int { level <= 6 ? 5 : level <= 30 ? 6 : 7 }
    public static func targetCount(level: Int) -> Int { min(9, 4 + level / 6) }

    public func puzzle(level: Int) -> WheelPuzzle? {
        let level = max(1, level)
        let length = Self.letterCount(level: level)
        let hardest: Difficulty = level <= 12 ? .easy : .medium
        let bases = bank.words(length: length).filter { $0.level <= hardest && [.noun, .adjective].contains($0.category) }
        guard !bases.isEmpty else { return nil }
        // Kelimeler bir kez sabit biçimde karıştırılır; her bölüm kendi diliminden başlar, böylece komşu bölümler çakışmaz.
        var order = SeededGenerator(text: "cember-\(length)")
        let shuffled = bases.shuffled(using: &order)
        var rng = SeededGenerator(seed: UInt64(level) &* 7_919)
        for attempt in 0..<min(Self.stride, shuffled.count) {
            let base = shuffled[(level * Self.stride + attempt) % shuffled.count].text
            if let puzzle = puzzle(level: level, base: base, rng: &rng) { return puzzle }
        }
        return nil
    }

    private func puzzle(level: Int, base: String, rng: inout SeededGenerator) -> WheelPuzzle? {
        let wanted = Self.targetCount(level: level)
        let formable = bank.entries(formableFrom: base)
        let candidates = formable.filter { $0.level <= .medium && $0.category != .verb && $0.text != base }
        guard candidates.count >= wanted - 1 else { return nil }
        let chosen = candidates.shuffled(using: &rng).sorted { $0.level < $1.level }.prefix(wanted - 1).map(\.text)
        let targets = (chosen + [base]).sorted { ($0.count, $0) < ($1.count, $1) }
        var letters = Array(base).shuffled(using: &rng)
        if String(letters) == base { letters.reverse() }
        let all = Set(formable.map(\.text)).union(bank.extraWords(formableFrom: base))
        return WheelPuzzle(level: level, letters: letters, targets: targets, bonus: all.subtracting(targets))
    }
}

public struct WheelGame: Codable, Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case found, bonus, alreadyFound, tooShort, unknown }

    public let puzzle: WheelPuzzle
    public private(set) var found: Set<String> = []
    public private(set) var bonusFound: Set<String> = []
    public private(set) var revealed: [String: Set<Int>] = [:]
    public private(set) var usedHint = false

    public init(puzzle: WheelPuzzle) { self.puzzle = puzzle }

    public var isComplete: Bool { found.count == puzzle.targets.count }
    public var score: Int {
        found.reduce(0) { $0 + $1.count * 10 } + bonusFound.reduce(0) { $0 + $1.count * 5 } + (isComplete && !usedHint ? 30 : 0)
    }

    public mutating func submit(_ raw: String) -> Outcome {
        let word = Turkish.normalize(raw)
        if word.count < 3 { return .tooShort }
        if found.contains(word) || bonusFound.contains(word) { return .alreadyFound }
        if puzzle.targets.contains(word) { found.insert(word); return .found }
        if puzzle.bonus.contains(word) { bonusFound.insert(word); return .bonus }
        return .unknown
    }

    /// Bulunmamış en kısa kelimenin kapalı ilk harfini açar; bütün harfleri açılan kelime bulunmuş sayılır.
    @discardableResult
    public mutating func revealLetter() -> String? {
        guard let word = puzzle.targets.first(where: { !found.contains($0) }) else { return nil }
        var open = revealed[word] ?? []
        guard let next = (0..<word.count).first(where: { !open.contains($0) }) else { return nil }
        open.insert(next)
        revealed[word] = open
        usedHint = true
        if open.count == word.count { found.insert(word) }
        return word
    }

    public func isOpen(_ word: String, at position: Int) -> Bool {
        found.contains(word) || revealed[word]?.contains(position) == true
    }

    public var result: GameResult {
        GameResult(mode: .wheel, score: score, won: isComplete, wordsFound: found.count + bonusFound.count,
                   bonusWords: bonusFound.count,
                   longestWord: found.union(bonusFound).max { ($0.count, $1) < ($1.count, $0) } ?? "",
                   usedHint: usedHint, perfect: isComplete && !usedHint)
    }
}
