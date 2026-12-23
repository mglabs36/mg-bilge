import Foundation

public struct QuizQuestion: Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case meaning = "Tanımı verilen kelime", idiom = "Ne anlama gelir?", synonym = "Eş anlamlısı", antonym = "Zıt anlamlısı"
    }

    public let kind: Kind
    public let prompt: String
    public let options: [String]
    public let answer: String
    /// Yanıttan sonra gösterilen öğretici açıklama.
    public let explanation: String
}

public struct QuizGenerator {
    public static let questionCount = 10
    private let bank: WordBank

    public init(bank: WordBank) { self.bank = bank }

    /// Seçilen zorlukta karışık on soru; o zorlukta soru yetmezse diğer zorluklardan tamamlanır.
    public func questions(level: Difficulty, using rng: inout some RandomNumberGenerator) -> [QuizQuestion] {
        let meanings = ordered(bank.meanings, level: level, by: \.level, using: &rng)
        let idioms = ordered(bank.idioms, level: level, by: \.level, using: &rng)
        var all: [QuizQuestion] = []
        all += meanings.prefix(4).map { meaning($0, using: &rng) }
        all += idioms.prefix(2).map { idiom($0, using: &rng) }
        all += bank.synonyms.shuffled(using: &rng).prefix(2).map { pair($0, .synonym, using: &rng) }
        all += bank.antonyms.shuffled(using: &rng).prefix(2).map { pair($0, .antonym, using: &rng) }
        return all.filter { $0.options.count == 4 }.shuffled(using: &rng)
    }

    private func ordered<T>(_ items: [T], level: Difficulty, by key: KeyPath<T, Difficulty>,
                            using rng: inout some RandomNumberGenerator) -> [T] {
        let mixed = items.shuffled(using: &rng)
        return mixed.filter { $0[keyPath: key] == level } + mixed.filter { $0[keyPath: key] != level }
    }

    private func meaning(_ m: Meaning, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        // Çeldiriciler aynı türden, önce aynı zorluktan ve doğru yanıtla eş anlamlı olmayanlardan seçilir.
        let related = relatives(of: m.word)
        let pool = ordered(bank.meanings.filter { $0.category == m.category && $0.word != m.word && !related.contains($0.word) },
                           level: m.level, by: \.level, using: &rng)
        return QuizQuestion(kind: .meaning, prompt: m.text, options: ([m.word] + pool.prefix(3).map(\.word)).shuffled(using: &rng),
                            answer: m.word, explanation: "\(m.word) (\(Turkish.lower(m.category.title))): \(m.text)")
    }

    private func idiom(_ i: Idiom, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        let pool = bank.idioms.filter { $0.phrase != i.phrase && $0.meaning != i.meaning }.shuffled(using: &rng)
        return QuizQuestion(kind: .idiom, prompt: i.phrase, options: ([i.meaning] + pool.prefix(3).map(\.meaning)).shuffled(using: &rng),
                            answer: i.meaning, explanation: "\(i.phrase): \(i.meaning)")
    }

    private func pair(_ p: WordPair, _ kind: QuizQuestion.Kind, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        let related = relatives(of: p.a).union(relatives(of: p.b)).union([p.a, p.b])
        let source = kind == .synonym ? bank.synonyms : bank.antonyms
        var others: [String] = []
        for word in source.map(\.b).shuffled(using: &rng) where !related.contains(word) && !others.contains(word) {
            others.append(word)
            if others.count == 3 { break }
        }
        let verb = kind == .synonym ? "eş anlamlıdır" : "zıt anlamlıdır"
        return QuizQuestion(kind: kind, prompt: p.a, options: (others + [p.b]).shuffled(using: &rng), answer: p.b,
                            explanation: "\(p.a) ile \(p.b) \(verb).")
    }

    /// Eş ya da zıt anlam listelerinde bu kelimeyle bağı olan kelimeler (iki adım öteye kadar).
    private func relatives(of word: String) -> Set<String> {
        let pairs = bank.synonyms + bank.antonyms
        func step(_ words: Set<String>) -> Set<String> {
            pairs.reduce(into: words) { if words.contains($1.a) || words.contains($1.b) { $0.insert($1.a); $0.insert($1.b) } }
        }
        return step(step([word]))
    }
}

public struct QuizGame: Equatable, Sendable {
    public let questions: [QuizQuestion]
    public private(set) var index = 0
    public private(set) var chosen: String?
    public private(set) var isAnswered = false
    public private(set) var removed: Set<String> = []
    public private(set) var correct = 0
    public private(set) var streak = 0
    public private(set) var score = 0
    public private(set) var usedHint = false

    public init(questions: [QuizQuestion]) { self.questions = questions }

    public var current: QuizQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    public var isOver: Bool { index >= questions.count }
    public var multiplier: Int { min(4, 1 + streak / 2) }
    public var canUseHint: Bool { !isAnswered && removed.isEmpty && current != nil }

    /// `option` nil ise süre dolmuştur. Doğruysa true döner.
    @discardableResult
    public mutating func answer(_ option: String?, timeLeft: Double = 0) -> Bool {
        guard let q = current, !isAnswered else { return false }
        isAnswered = true
        chosen = option
        guard option == q.answer else { streak = 0; return false }
        streak += 1
        correct += 1
        score += (10 + Int(max(0, min(1, timeLeft)) * 5)) * multiplier
        return true
    }

    public mutating func next() {
        guard isAnswered else { return }
        index += 1
        isAnswered = false
        chosen = nil
        removed = []
    }

    public mutating func removeTwoOptions() {
        guard canUseHint, let q = current else { return }
        removed = Set(q.options.filter { $0 != q.answer }.prefix(2))
        usedHint = true
    }

    public var result: GameResult {
        let perfect = !questions.isEmpty && correct == questions.count
        return GameResult(mode: .quiz, score: score, won: correct * 2 >= questions.count, correctAnswers: correct,
                          usedHint: usedHint, perfect: perfect)
    }
}
