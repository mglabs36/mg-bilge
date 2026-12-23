import Foundation

/// Şimşek Turu: söylenen doğru mu, yanlış mı?
public struct LightningGame: Equatable, Sendable {
    public struct Claim: Equatable, Sendable {
        public let question: QuizQuestion
        /// Doğruymuş gibi söylenen yanıt.
        public let claimed: String
        public var isTrue: Bool { claimed == question.answer }
    }

    public static let seconds = 60.0
    public static let penalty = 3.0

    public let claims: [Claim]
    public private(set) var index = 0
    public private(set) var correct = 0
    public private(set) var streak = 0
    public private(set) var score = 0
    public private(set) var missed: [QuizQuestion] = []

    public init(bank: WordBank, level: Difficulty, count: Int = 60, using rng: inout some RandomNumberGenerator) {
        let generator = QuizGenerator(bank: bank)
        var claims: [Claim] = [], seen = Set<String>()
        for _ in 0..<12 where claims.count < count {
            for q in generator.questions(level: level, using: &rng) where q.kind != .idiom && seen.insert(q.id).inserted {
                let lie = q.options.first { $0 != q.answer } ?? q.answer
                claims.append(Claim(question: q, claimed: Bool.random(using: &rng) ? q.answer : lie))
            }
        }
        self.claims = Array(claims.prefix(count))
    }

    public var current: Claim? { claims.indices.contains(index) ? claims[index] : nil }
    public var multiplier: Int { min(5, 1 + streak / 3) }

    @discardableResult
    public mutating func answer(_ saysTrue: Bool) -> Bool {
        guard let claim = current else { return false }
        index += 1
        guard saysTrue == claim.isTrue else {
            streak = 0
            missed.append(claim.question)
            return false
        }
        streak += 1
        correct += 1
        score += 5 * multiplier
        return true
    }

    public var result: GameResult {
        GameResult(mode: .lightning, score: score, won: correct >= 10, correctAnswers: correct, perfect: correct >= 15 && missed.isEmpty)
    }
}
