import Foundation

public enum ChainError: LocalizedError, Equatable {
    case tooShort, wrongLetter(Character), used, unknown

    public var errorDescription: String? {
        switch self {
        case .tooShort: return "En az üç harfli bir kelime yaz."
        case .wrongLetter(let letter): return "Kelime \(Turkish.upper(letter)) ile başlamalı."
        case .used: return "Bu kelime zincirde var."
        case .unknown: return "Bu kelime sözlükte yok."
        }
    }
}

/// Oyuncu ile Bilge'nin sırayla kelime söylediği zincir.
public struct ChainGame: Sendable {
    public struct Link: Equatable, Identifiable, Sendable {
        public let id: Int
        public let word: String
        public let byPlayer: Bool
    }

    public private(set) var links: [Link] = []
    public private(set) var score = 0
    public private(set) var usedHint = false
    private var used: Set<String> = []
    private let bank: WordBank
    /// Bilge'nin sözcük dağarcığı: zorluk arttıkça genişler.
    private let vocabulary: Difficulty

    public init(bank: WordBank, level: Difficulty, using rng: inout some RandomNumberGenerator) {
        self.bank = bank
        vocabulary = level
        let openings = bank.entries.filter { $0.level == .easy && $0.category != .verb && Self.isFair($0.text, in: bank) }
        if let first = openings.randomElement(using: &rng) { add(first.text, byPlayer: false) }
    }

    public var playerWords: Int { links.filter(\.byPlayer).count }
    public var requiredLetter: Character? { links.last.flatMap { Self.nextLetter(after: $0.word) } }
    /// Her turda yarım saniye azalan süre.
    public var timeLimit: Double { max(9, 22 - Double(playerWords) * 0.5) }

    /// Türkçede ğ ile başlayan kelime olmadığından ondan önceki harfe geçilir.
    public static func nextLetter(after word: String) -> Character? { word.last { $0 != "ğ" } }

    /// Oyuncuya yeterince seçenek bırakan kelimeler (j, ı gibi harflerde sıkışmasın).
    private static func isFair(_ word: String, in bank: WordBank) -> Bool {
        nextLetter(after: word).map { bank.words(startingWith: $0).count >= 40 } ?? false
    }

    public mutating func play(_ raw: String) throws {
        let word = Turkish.normalize(raw)
        guard word.count >= 3 else { throw ChainError.tooShort }
        if let letter = requiredLetter, word.first != letter { throw ChainError.wrongLetter(letter) }
        guard !used.contains(word) else { throw ChainError.used }
        guard bank.isWord(word) else { throw ChainError.unknown }
        add(word, byPlayer: true)
        score += word.count * 4 + min(20, playerWords)
    }

    /// Bilge'nin hamlesi. Söyleyecek kelimesi kalmadıysa false döner, oyuncu kazanır.
    @discardableResult
    public mutating func reply(using rng: inout some RandomNumberGenerator) -> Bool {
        guard let word = options(fairOnly: true).randomElement(using: &rng) else { return false }
        add(word, byPlayer: false)
        return true
    }

    public mutating func suggestion(using rng: inout some RandomNumberGenerator) -> String? {
        guard let word = options(fairOnly: false).randomElement(using: &rng) else { return nil }
        usedHint = true
        return word
    }

    private func options(fairOnly: Bool) -> [String] {
        guard let letter = requiredLetter else { return [] }
        return bank.words(startingWith: letter)
            .filter { $0.level <= vocabulary && !used.contains($0.text) && (!fairOnly || Self.isFair($0.text, in: bank)) }
            .map(\.text)
    }

    private mutating func add(_ word: String, byPlayer: Bool) {
        links.append(Link(id: links.count, word: word, byPlayer: byPlayer))
        used.insert(word)
    }

    public var result: GameResult {
        GameResult(mode: .chain, score: score, won: playerWords >= 5, wordsFound: playerWords,
                   longestWord: links.filter(\.byPlayer).map(\.word).max { $0.count < $1.count } ?? "",
                   usedHint: usedHint, perfect: playerWords >= 15 && !usedHint)
    }
}
