import Foundation

public struct Quest: Codable, Equatable, Identifiable, Sendable {
    public enum Goal: String, Codable, CaseIterable, Sendable {
        case playRounds, findWords, quizCorrect, winHidden, finishWheel, bonusWords, longWord, chainWords, winWithoutHint, winBattle, finishSearch
    }

    public let goal: Goal
    public let target: Int
    public let reward: Int
    public internal(set) var progress = 0

    public var id: String { goal.rawValue }
    public var isDone: Bool { progress >= target }

    init(goal: Goal, target: Int, reward: Int) { self.goal = goal; self.target = target; self.reward = reward }

    public var title: String {
        switch goal {
        case .playRounds: return "\(target) tur tamamla"
        case .findWords: return "\(target) kelime bul"
        case .quizCorrect: return "Bilgi Turu'nda \(target) doğru yanıt ver"
        case .winHidden: return "Gizli Kelime'yi çöz"
        case .finishWheel: return "Harf Çemberi'nde \(target) bölüm bitir"
        case .bonusWords: return "\(target) bonus kelime yakala"
        case .longWord: return "En az \(target) harfli bir kelime bul"
        case .chainWords: return "Tek zincirde \(target) kelime söyle"
        case .winWithoutHint: return "\(target) turu ipucusuz kazan"
        case .winBattle: return "Söz Savaşı'nda \(target) düşman yen"
        case .finishSearch: return "Kelime Avı'nda \(target) tablo bitir"
        }
    }

    mutating func apply(_ r: GameResult) {
        switch goal {
        case .playRounds: progress += 1
        case .findWords: progress += r.wordsFound
        case .quizCorrect: progress += r.correctAnswers
        case .winHidden: progress += r.mode == .hidden && r.won ? 1 : 0
        case .finishWheel: progress += r.mode == .wheel && r.won ? 1 : 0
        case .bonusWords: progress += r.bonusWords
        case .longWord: progress = max(progress, r.longestWord.count)
        case .chainWords: progress = max(progress, r.mode == .chain ? r.wordsFound : 0)
        case .winBattle: progress += r.mode == .battle && r.won ? 1 : 0
        case .finishSearch: progress += r.mode == .search && r.won ? 1 : 0
        case .winWithoutHint: progress += r.won && !r.usedHint ? 1 : 0
        }
        progress = min(progress, target)
    }
}

/// Her gün yenilenen üç görev. Aynı günün görevleri her açılışta aynıdır.
public struct DailyQuests: Codable, Equatable, Sendable {
    public let day: DayKey
    public internal(set) var quests: [Quest]

    public init(day: DayKey) {
        self.day = day
        let pool = [Quest(goal: .playRounds, target: 3, reward: 15), Quest(goal: .findWords, target: 20, reward: 20),
                    Quest(goal: .quizCorrect, target: 12, reward: 20), Quest(goal: .winHidden, target: 1, reward: 20),
                    Quest(goal: .finishWheel, target: 2, reward: 20), Quest(goal: .bonusWords, target: 3, reward: 25),
                    Quest(goal: .longWord, target: 7, reward: 20), Quest(goal: .chainWords, target: 8, reward: 25),
                    Quest(goal: .winWithoutHint, target: 2, reward: 25), Quest(goal: .winBattle, target: 2, reward: 25),
                    Quest(goal: .finishSearch, target: 1, reward: 20)]
        var rng = SeededGenerator(text: "gorev-" + day.description)
        quests = Array(pool.shuffled(using: &rng).prefix(3))
    }

    /// Bu turla tamamlanan görevleri döndürür.
    mutating func apply(_ result: GameResult) -> [Quest] {
        var completed: [Quest] = []
        for i in quests.indices where !quests[i].isDone {
            quests[i].apply(result)
            if quests[i].isDone { completed.append(quests[i]) }
        }
        return completed
    }
}
