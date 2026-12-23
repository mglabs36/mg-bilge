import Foundation

public enum LetterMark: Int, Codable, Comparable, Sendable {
    case absent, present, correct
    public static func < (a: LetterMark, b: LetterMark) -> Bool { a.rawValue < b.rawValue }
}

public enum GuessError: LocalizedError, Equatable {
    case wrongLength, unknownWord, repeated, finished

    public var errorDescription: String? {
        switch self {
        case .wrongLength: return "Kelime beş harfli olmalı."
        case .unknownWord: return "Bu kelime sözlükte yok."
        case .repeated: return "Bunu zaten denedin."
        case .finished: return "Oyun bitti."
        }
    }
}

public struct HiddenGame: Codable, Equatable, Sendable {
    public static let length = 5
    public static let maxGuesses = 6

    public let answer: String
    public let isDaily: Bool
    public private(set) var guesses: [String] = []
    public private(set) var hints: Set<Int> = []

    public init(answer: String, isDaily: Bool) { self.answer = answer; self.isDaily = isDaily }

    public var isWon: Bool { guesses.last == answer }
    public var isOver: Bool { isWon || guesses.count >= Self.maxGuesses }
    public var score: Int { isWon ? 40 + (Self.maxGuesses - guesses.count) * 20 : 10 }

    public mutating func submit(_ raw: String, bank: WordBank) throws {
        let word = Turkish.normalize(raw)
        guard !isOver else { throw GuessError.finished }
        guard word.count == Self.length else { throw GuessError.wrongLength }
        guard !guesses.contains(word) else { throw GuessError.repeated }
        guard word == answer || bank.isGuessable(word) else { throw GuessError.unknownWord }
        guesses.append(word)
    }

    /// Aynı harf iki kez geçtiğinde önce doğru yerdekiler, sonra kalan adet kadar "başka yerde" işaretlenir.
    public static func marks(for guess: String, answer: String) -> [LetterMark] {
        let g = Array(guess), a = Array(answer)
        var marks = [LetterMark](repeating: .absent, count: g.count)
        var left: [Character: Int] = [:]
        for i in a.indices {
            if i < g.count, g[i] == a[i] { marks[i] = .correct } else { left[a[i], default: 0] += 1 }
        }
        for i in g.indices where marks[i] != .correct {
            if let n = left[g[i]], n > 0 { marks[i] = .present; left[g[i]] = n - 1 }
        }
        return marks
    }

    public func marks(for guess: String) -> [LetterMark] { Self.marks(for: guess, answer: answer) }

    /// Klavyede her harfin şimdiye kadarki en iyi işareti.
    public var keyboard: [Character: LetterMark] {
        var best: [Character: LetterMark] = [:]
        for guess in guesses {
            for (letter, mark) in zip(guess, marks(for: guess)) { best[letter] = max(best[letter] ?? .absent, mark) }
        }
        return best
    }

    /// Henüz yeri bulunmamış bir harfi açar.
    public mutating func revealPosition() -> Int? {
        let solved = Set(guesses.flatMap { guess in marks(for: guess).enumerated().filter { $1 == .correct }.map(\.offset) })
        guard let next = (0..<Self.length).first(where: { !solved.contains($0) && !hints.contains($0) }) else { return nil }
        hints.insert(next)
        return next
    }

    public var result: GameResult {
        GameResult(mode: .hidden, score: score, won: isWon, wordsFound: isWon ? 1 : 0, longestWord: isWon ? answer : "",
                   usedHint: !hints.isEmpty, perfect: isWon && guesses.count <= 3 && hints.isEmpty, isDaily: isDaily)
    }
}

public struct HiddenGenerator {
    private let answers: [String]
    private let dailyAnswers: [String]

    public init(bank: WordBank) {
        dailyAnswers = bank.dailyWords
        answers = bank.words(length: HiddenGame.length).filter { $0.category != .verb && $0.level <= .medium }.map(\.text)
    }

    public func daily(_ day: DayKey) -> HiddenGame? {
        var rng = SeededGenerator(text: "gizli-" + day.description)
        return dailyAnswers.randomElement(using: &rng).map { HiddenGame(answer: $0, isDaily: true) }
    }

    public func practice(using rng: inout some RandomNumberGenerator) -> HiddenGame? {
        answers.randomElement(using: &rng).map { HiddenGame(answer: $0, isDaily: false) }
    }
}

extension HiddenGame {
    /// Paylaşılacak sonuç: kelimeyi ele vermeden yalnızca renkli kareler.
    public func shareText(day: DayKey) -> String {
        let rows = guesses.map { guess in marks(for: guess).map { $0 == .correct ? "🟩" : $0 == .present ? "🟨" : "⬛️" }.joined() }
        let title = isDaily ? "Bilge, Günün Kelimesi \(day)" : "Bilge, Gizli Kelime"
        return "\(title) \(isWon ? "\(guesses.count)" : "X")/\(Self.maxGuesses)\n\n" + rows.joined(separator: "\n")
    }
}
