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
    public var battlesWon = 0
    public var searchesWon = 0

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        rounds = c.value(.rounds, or: 0); wins = c.value(.wins, or: 0); wordsFound = c.value(.wordsFound, or: 0)
        bonusWords = c.value(.bonusWords, or: 0); quizCorrect = c.value(.quizCorrect, or: 0); perfectRounds = c.value(.perfectRounds, or: 0)
        hintlessWins = c.value(.hintlessWins, or: 0); hiddenWins = c.value(.hiddenWins, or: 0); bestChain = c.value(.bestChain, or: 0)
        questsCompleted = c.value(.questsCompleted, or: 0); longestWord = c.value(.longestWord, or: "")
        roundsByMode = c.value(.roundsByMode, or: [:]); bestScores = c.value(.bestScores, or: [:])
        battlesWon = c.value(.battlesWon, or: 0); searchesWon = c.value(.searchesWon, or: 0)
    }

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
    /// Yarım kalan Harf Çemberi bölümü.
    public var wheelGame: WheelGame?
    /// Söz Savaşı'nda kazanılan son durak.
    public var campaign = 0
    public var notebook = Notebook()
    public var hero = Hero.ata
    public var outfit = Outfit.all[0].id
    public var ownedOutfits: Set<String> = [Outfit.all[0].id]
    /// Üç boyutlu dünyanın kaydı (JSON metni). Çekirdek içeriğine bakmaz, yalnızca saklar.
    public var world: String?

    public init() {}

    /// Alan alan okunur: eski sürümün kaydı yeni alanlar yüzünden silinmez, bozuk tek alan bütün kaydı götürmez.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Puan her kayıtta vardır; yoksa bu bir ilerleme dosyası değildir.
        xp = try c.decode(Int.self, forKey: .xp)
        feathers = c.value(.feathers, or: 60); streak = c.value(.streak, or: 0); bestStreak = c.value(.bestStreak, or: 0)
        lastPlayed = c.value(.lastPlayed, or: nil); wheelLevel = c.value(.wheelLevel, or: 1); stats = c.value(.stats, or: Statistics())
        achievements = c.value(.achievements, or: [:]); quests = c.value(.quests, or: nil); dailyHidden = c.value(.dailyHidden, or: nil)
        wheelGame = c.value(.wheelGame, or: nil); campaign = c.value(.campaign, or: 0); notebook = c.value(.notebook, or: Notebook())
        hero = c.value(.hero, or: .ata); outfit = c.value(.outfit, or: Outfit.all[0].id)
        ownedOutfits = c.value(.ownedOutfits, or: [Outfit.all[0].id])
        world = c.value(.world, or: nil)
    }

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
