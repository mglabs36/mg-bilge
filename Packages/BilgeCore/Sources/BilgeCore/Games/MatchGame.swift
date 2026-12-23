import Foundation

public struct MatchGame: Equatable, Sendable {
    public enum Relation: String, CaseIterable, Sendable { case synonym = "Eş anlamlılar", antonym = "Zıt anlamlılar" }

    public static let pairCount = 6

    public let relation: Relation
    public let pairs: [WordPair]
    public let left: [String]
    public let right: [String]
    public private(set) var matched: Set<WordPair> = []
    public private(set) var mistakes = 0
    public private(set) var usedHint = false

    public init(relation: Relation, bank: WordBank, using rng: inout some RandomNumberGenerator) {
        self.relation = relation
        // Aynı kelime iki çiftte geçerse eşleştirme belirsizleşir; yalnızca ayrık çiftler alınır.
        var used = Set<String>(), pairs: [WordPair] = []
        let source = relation == .synonym ? bank.synonyms : bank.antonyms
        let linked = Self.linkedWords(bank.synonyms + bank.antonyms)
        for pair in source.shuffled(using: &rng) where pairs.count < Self.pairCount {
            let group = (linked[pair.a] ?? []).union(linked[pair.b] ?? []).union([pair.a, pair.b])
            guard used.isDisjoint(with: [pair.a, pair.b]) else { continue }
            pairs.append(pair)
            used.formUnion(group)
        }
        self.pairs = pairs
        left = pairs.map(\.a).shuffled(using: &rng)
        right = pairs.map(\.b).shuffled(using: &rng)
    }

    private static func linkedWords(_ pairs: [WordPair]) -> [String: Set<String>] {
        pairs.reduce(into: [:]) { $0[$1.a, default: []].insert($1.b); $0[$1.b, default: []].insert($1.a) }
    }

    public var isComplete: Bool { matched.count == pairs.count }
    public var score: Int { max(0, matched.count * 12 - mistakes * 4) + (isComplete && mistakes == 0 && !usedHint ? 20 : 0) }

    public func isMatched(_ word: String) -> Bool { matched.contains { $0.contains(word) } }

    public mutating func tryMatch(left a: String, right b: String) -> Bool {
        guard let pair = pairs.first(where: { $0.a == a && $0.b == b }), !matched.contains(pair) else {
            mistakes += 1
            return false
        }
        matched.insert(pair)
        return true
    }

    public mutating func revealPair() -> WordPair? {
        guard let pair = pairs.first(where: { !matched.contains($0) }) else { return nil }
        matched.insert(pair)
        usedHint = true
        return pair
    }

    public var result: GameResult {
        GameResult(mode: .match, score: score, won: isComplete, usedHint: usedHint,
                   perfect: isComplete && mistakes == 0 && !usedHint)
    }
}
