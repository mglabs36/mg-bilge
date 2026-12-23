import Foundation

/// Defterdeki bir kart: yanlış yanıtlanan ya da oyuncunun eklediği bilgi.
public struct NoteCard: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let kind: QuizQuestion.Kind
    public let prompt: String
    public let answer: String
    public let explanation: String
    /// Kaçıncı kutuda: her doğru yanıtta bir ileri gider, yanlışta başa döner.
    public internal(set) var box = 0
    /// Yeniden sorulacağı gün (gün sayısı).
    public internal(set) var due: Int

    public var isLearned: Bool { box >= Notebook.intervals.count }
}

/// Aralıklı tekrar defteri. Bilinen kart giderek daha seyrek, bilinmeyen kart ertesi gün yeniden sorulur.
public struct Notebook: Codable, Equatable, Sendable {
    /// Kutudan kutuya bekleme (gün). Son kutuyu da geçen kart öğrenilmiş sayılır.
    public static let intervals = [1, 2, 4, 9, 20]
    static let limit = 400

    public private(set) var cards: [String: NoteCard] = [:]
    public init() {}

    public var learned: Int { cards.values.filter(\.isLearned).count }
    public var sorted: [NoteCard] { cards.values.sorted { ($0.isLearned ? 1 : 0, $0.due, $0.prompt) < ($1.isLearned ? 1 : 0, $1.due, $1.prompt) } }
    public func due(on day: DayKey) -> [NoteCard] { sorted.filter { !$0.isLearned && $0.due <= day.number } }

    /// Bilinemeyen soru deftere girer; zaten varsa ilk kutuya döner.
    public mutating func miss(_ q: QuizQuestion, day: DayKey) {
        if cards[q.id] == nil, cards.count >= Self.limit, let old = cards.values.filter(\.isLearned).min(by: { $0.due < $1.due }) ?? cards.values.min(by: { $0.due < $1.due }) {
            cards[old.id] = nil
        }
        cards[q.id] = NoteCard(id: q.id, kind: q.kind, prompt: q.prompt, answer: q.answer, explanation: q.explanation, due: day.number + 1)
    }

    /// Defterde olan ve zamanı gelmiş kart doğru bilinirse bir sonraki kutuya geçer.
    public mutating func hit(_ q: QuizQuestion, day: DayKey) {
        guard var card = cards[q.id], !card.isLearned, card.due <= day.number else { return }
        card.box += 1
        card.due = day.number + (Self.intervals.indices.contains(card.box) ? Self.intervals[card.box] : 0)
        cards[q.id] = card
    }

    /// Oyuncunun kendi eklediği kelime; ertesi gün sorulur.
    public mutating func add(_ m: Meaning, day: DayKey) {
        guard !contains(m) else { return }
        miss(QuizQuestion(meaning: m), day: day)
    }

    public func contains(_ m: Meaning) -> Bool { cards[QuizQuestion(meaning: m).id] != nil }

    public mutating func remove(_ id: String) { cards[id] = nil }
}
