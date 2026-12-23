import Foundation

public struct Statistics: Codable, Equatable, Sendable {
    public var rounds = 0
    public var wins = 0
    public var wordsFound = 0
    public var bonusWords = 0
    public var quizCorrect = 0
    public var perfectRounds = 0
    public var hintlessWins = 0
    public var hiddenWins = 0
    public var bestChain = 0
    public var questsCompleted = 0
    public var longestWord = ""
    public var roundsByMode: [String: Int] = [:]
    public var bestScores: [String: Int] = [:]

    public init() {}
    public func rounds(of mode: GameMode) -> Int { roundsByMode[mode.rawValue] ?? 0 }
    public func bestScore(of mode: GameMode) -> Int { bestScores[mode.rawValue] ?? 0 }
}

/// Oyuncunun kaydedilen bütün durumu.
public struct PlayerProgress: Codable, Equatable, Sendable {
    public var xp = 0
    /// Oyun içi para: ipuçlarında harcanır. Gerçek parayla satılmaz.
    public var feathers = 60
    public var streak = 0
    public var bestStreak = 0
    public var lastPlayed: DayKey?
    public var wheelLevel = 1
    public var stats = Statistics()
    /// Kazanılan başarım -> kazanıldığı gün.
    public var achievements: [String: DayKey] = [:]
    public var quests: DailyQuests?
    public var dailyHidden: DailyHidden?

    public init() {}

    public struct DailyHidden: Codable, Equatable, Sendable {
        public let day: DayKey
        public var game: HiddenGame
        public init(day: DayKey, game: HiddenGame) { self.day = day; self.game = game }
    }

    public var level: LevelInfo { LevelInfo(xp: xp) }

    /// Seri yalnızca bugün ya da dün oynandıysa sürüyor sayılır.
    public func currentStreak(on day: DayKey) -> Int {
        guard let last = lastPlayed else { return 0 }
        return last == day || last.isYesterday(of: day) ? streak : 0
    }
}

/// Toplam puandan seviye. n. seviyeyi geçmek 100 + 40·(n−1) puan ister.
public struct LevelInfo: Equatable, Sendable {
    public let number: Int
    public let xpInLevel: Int
    public let xpForNext: Int

    public init(xp: Int) {
        var level = 1, left = max(0, xp)
        while left >= Self.cost(of: level) { left -= Self.cost(of: level); level += 1 }
        number = level
        xpInLevel = left
        xpForNext = Self.cost(of: level)
    }

    static func cost(of level: Int) -> Int { 100 + 40 * (level - 1) }

    public var fraction: Double { Double(xpInLevel) / Double(xpForNext) }

    public var title: String {
        switch number {
        case ..<3: return "Meraklı"
        case ..<6: return "Çırak"
        case ..<10: return "Kalfa"
        case ..<15: return "Usta"
        case ..<22: return "Söz Ustası"
        case ..<30: return "Âlim"
        default: return "Bilge"
        }
    }
}
