import Foundation

public struct QuizQuestion: Equatable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable {
        case meaning, idiom, synonym, antonym

        public var title: String {
            switch self {
            case .meaning: return "Tanımı verilen kelime"
            case .idiom: return "Ne anlama gelir?"
            case .synonym: return "Eş anlamlısı"
            case .antonym: return "Zıt anlamlısı"
            }
        }
    }

    public var id: String { kind.rawValue + "|" + prompt }

    public let kind: Kind
    public let prompt: String
    public let options: [String]
    public let answer: String
    /// Yanıttan sonra gösterilen öğretici açıklama.
    public let explanation: String
}

extension QuizQuestion {
    init(meaning m: Meaning, options: [String] = []) {
        self.init(kind: .meaning, prompt: m.text, options: options, answer: m.word,
                  explanation: "\(Spelling.display(m.word)) (\(Turkish.lower(m.category.title))): \(m.text)")
    }
}

public struct QuizGenerator {
    public static let questionCount = 10
    private let bank: WordBank

    public init(bank: WordBank) { self.bank = bank }

    /// Seçilen zorlukta on soru; o zorlukta soru yetmezse diğerlerinden tamamlanır.
    /// `topic` verilirse yalnızca o paketin içeriği sorulur, çeldiriciler yetmezse bütün sözlükten alınır.
    public func questions(level: Difficulty, topic: ContentPack? = nil, using rng: inout some RandomNumberGenerator) -> [QuizQuestion] {
        let meanings = ordered(topic?.meanings ?? bank.meanings, level: level, by: \.level, using: &rng)
        let idioms = ordered(topic?.idioms ?? bank.idioms, level: level, by: \.level, using: &rng)
        let synonyms = (topic?.synonyms ?? bank.synonyms).shuffled(using: &rng)
        let antonyms = (topic?.antonyms ?? bank.antonyms).shuffled(using: &rng)

        // Her türden payı kadar alınır; bir tür eksikse boşluğu ötekiler doldurur.
        var counts = [min(4, meanings.count), min(2, idioms.count), min(2, synonyms.count), min(2, antonyms.count)]
        let available = [meanings.count, idioms.count, synonyms.count, antonyms.count]
        while counts.reduce(0, +) < Self.questionCount, let i = counts.indices.filter({ counts[$0] < available[$0] }).min(by: { counts[$0] < counts[$1] }) {
            counts[i] += 1
        }
        var all: [QuizQuestion] = []
        for m in meanings.prefix(counts[0]) { all.append(meaning(m, topic: topic, using: &rng)) }
        for i in idioms.prefix(counts[1]) { all.append(idiom(i, topic: topic, using: &rng)) }
        for p in synonyms.prefix(counts[2]) { all.append(pair(p, .synonym, topic: topic, using: &rng)) }
        for p in antonyms.prefix(counts[3]) { all.append(pair(p, .antonym, topic: topic, using: &rng)) }
        return all.filter { $0.options.count == 4 }.shuffled(using: &rng)
    }

    /// Defterdeki kartları yeniden sorar.
    public func review(_ cards: [NoteCard], using rng: inout some RandomNumberGenerator) -> [QuizQuestion] {
        cards.map { card in
            let choices: [String]
            switch card.kind {
            case .meaning:
                let category = bank.meaning(of: card.answer)?.category
                let related = relatives(of: card.answer)
                choices = bank.meanings.shuffled(using: &rng).filter { (category == nil || $0.category == category) && !related.contains($0.word) }.map(\.word)
            case .idiom: choices = bank.idioms.shuffled(using: &rng).map(\.meaning)
            case .synonym, .antonym: choices = pairDistractors(WordPair(card.prompt, card.answer), card.kind, topic: nil, using: &rng)
            }
            return QuizQuestion(kind: card.kind, prompt: card.prompt, options: options(card.answer, from: choices, using: &rng),
                                answer: card.answer, explanation: card.explanation)
        }.filter { $0.options.count == 4 }
    }

    /// Bilgelik Vuruşu için tek soru.
    public func single(level: Difficulty, using rng: inout some RandomNumberGenerator) -> QuizQuestion? { questions(level: level, using: &rng).first }

    private func ordered<T>(_ items: [T], level: Difficulty, by key: KeyPath<T, Difficulty>,
                            using rng: inout some RandomNumberGenerator) -> [T] {
        let mixed = items.shuffled(using: &rng)
        return mixed.filter { $0[keyPath: key] == level } + mixed.filter { $0[keyPath: key] != level }
    }

    /// Doğru yanıta üç farklı çeldirici ekleyip karıştırır; adaylar öncelik sırasıyla gelir.
    private func options(_ answer: String, from candidates: [String], using rng: inout some RandomNumberGenerator) -> [String] {
        var result = [answer]
        for c in candidates where !result.contains(c) {
            result.append(c)
            if result.count == 4 { break }
        }
        return result.shuffled(using: &rng)
    }

    private func meaning(_ m: Meaning, topic: ContentPack?, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        // Çeldiriciler aynı türden, önce aynı konu ve zorluktan, doğru yanıtla eş anlamlı olmayanlardan seçilir.
        let related = relatives(of: m.word)
        let near = ordered(topic?.meanings ?? [], level: m.level, by: \.level, using: &rng)
        let far = ordered(bank.meanings, level: m.level, by: \.level, using: &rng)
        let pool = (near + far).filter { $0.category == m.category && !related.contains($0.word) }.map(\.word)
        return QuizQuestion(meaning: m, options: options(m.word, from: pool, using: &rng))
    }

    private func idiom(_ i: Idiom, topic: ContentPack?, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        let pool = (topic?.idioms ?? []).shuffled(using: &rng) + bank.idioms.shuffled(using: &rng)
        return QuizQuestion(kind: .idiom, prompt: i.phrase, options: options(i.meaning, from: pool.map(\.meaning), using: &rng),
                            answer: i.meaning, explanation: "\(i.phrase): \(i.meaning)")
    }

    private func pair(_ p: WordPair, _ kind: QuizQuestion.Kind, topic: ContentPack?, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        let pool = pairDistractors(p, kind, topic: topic, using: &rng)
        let verb = kind == .synonym ? "eş anlamlıdır" : "zıt anlamlıdır"
        return QuizQuestion(kind: kind, prompt: p.a, options: options(p.b, from: pool, using: &rng), answer: p.b,
                            explanation: "\(Spelling.display(p.a)) ile \(Spelling.display(p.b)) \(verb).")
    }

    /// Şıklar yanıtla aynı türden seçilir; sıfatın yanında fiil durunca yanıt kendini ele verir.
    private func pairDistractors(_ p: WordPair, _ kind: QuizQuestion.Kind, topic: ContentPack?, using rng: inout some RandomNumberGenerator) -> [String] {
        let related = relatives(of: p.a).union(relatives(of: p.b)).union([p.a, p.b])
        let near = (kind == .synonym ? topic?.synonyms : topic?.antonyms) ?? []
        let pool = (near.shuffled(using: &rng) + bank.synonyms.shuffled(using: &rng) + bank.antonyms.shuffled(using: &rng))
            .flatMap { [$0.b, $0.a] }.filter { !related.contains($0) }
        let wanted = wordClass(p.b)
        // Birbirinin eşi ya da zıttı olan iki şık yan yana gelirse ikisi de elenir; bu yüzden her aileden tek kelime alınır.
        var result: [String] = [], used = Set<String>()
        for word in pool.filter({ wordClass($0) == wanted }) + pool.filter({ wordClass($0) != wanted }) where !used.contains(word) {
            result.append(word)
            used.formUnion(relatives(of: word))
            if result.count == 3 { break }
        }
        return result
    }

    private func wordClass(_ word: String) -> WordCategory {
        if word.count > 4, word.hasSuffix("mak") || word.hasSuffix("mek") { return .verb }
        return bank.entry(word)?.category ?? .noun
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
    public private(set) var missed: [QuizQuestion] = []
    public private(set) var known: [QuizQuestion] = []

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
        guard option == q.answer else { streak = 0; missed.append(q); return false }
        known.append(q)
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
        let perfect = questions.count >= QuizGenerator.questionCount && correct == questions.count
        return GameResult(mode: .quiz, score: score, won: correct * 2 >= questions.count, correctAnswers: correct,
                          usedHint: usedHint, perfect: perfect)
    }
}
