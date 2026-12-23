import Foundation

/// Bir turun kazandırdıkları; sonuç ekranı bunu gösterir.
public struct RewardSummary: Equatable, Sendable {
    public var xp = 0
    public var feathers = 0
    public var levelBefore = 1
    public var levelAfter = 1
    public var completedQuests: [Quest] = []
    public var newAchievements: [String] = []
    public var isBestScore = false
    public var won = false
    public var perfect = false
    public var leveledUp: Bool { levelAfter > levelBefore }

    public init(levelBefore: Int = 1) { self.levelBefore = levelBefore }
}

/// İlerleme kuralları. Saf işlevlerden oluşur: durum alır, yeni durum verir; dosya ya da saat bilmez.
public enum ProgressEngine {
    static let levelUpReward = 25

    /// Gün değiştiyse günlük görevleri yeniler.
    public static func refresh(_ p: inout PlayerProgress, day: DayKey) {
        if p.quests?.day != day { p.quests = DailyQuests(day: day) }
        if let daily = p.dailyHidden, daily.day != day { p.dailyHidden = nil }
    }

    public static func apply(_ result: GameResult, to p: inout PlayerProgress, day: DayKey) -> RewardSummary {
        refresh(&p, day: day)
        var reward = RewardSummary(levelBefore: p.level.number)
        reward.won = result.won
        reward.perfect = result.perfect
        updateStreak(&p, day: day)
        reward.isBestScore = updateStats(&p.stats, with: result)
        if result.mode == .wheel, result.won { p.wheelLevel += 1; p.wheelGame = nil }
        if result.mode == .battle, result.won { p.campaign = max(p.campaign, result.stage) }

        reward.completedQuests = p.quests?.apply(result) ?? []
        p.stats.questsCompleted += reward.completedQuests.count

        reward.xp = max(0, result.score) + (result.isDaily && result.won ? 50 : 0)
        p.xp += reward.xp
        reward.levelAfter = p.level.number

        reward.feathers = result.bonusWords * 2 + (result.won ? 5 : 0) + (result.perfect ? 5 : 0)
        reward.feathers += reward.completedQuests.reduce(0) { $0 + $1.reward }
        reward.feathers += (reward.levelAfter - reward.levelBefore) * levelUpReward

        for a in Achievement.all where p.achievements[a.id] == nil && a.progress(in: p) >= a.target {
            p.achievements[a.id] = day
            reward.newAchievements.append(a.id)
            reward.feathers += a.reward
        }
        p.feathers += reward.feathers
        return reward
    }

    /// Bilgi sorularının sonucunu deftere işler.
    public static func note(missed: [QuizQuestion], known: [QuizQuestion], in p: inout PlayerProgress, day: DayKey) {
        known.forEach { p.notebook.hit($0, day: day) }
        missed.forEach { p.notebook.miss($0, day: day) }
    }

    /// Kuşamı giydirir; henüz alınmadıysa tüyle satın alır.
    public static func wear(_ outfit: Outfit, in p: inout PlayerProgress) -> Bool {
        if !p.ownedOutfits.contains(outfit.id) {
            guard spend(outfit.price, from: &p) else { return false }
            p.ownedOutfits.insert(outfit.id)
        }
        p.outfit = outfit.id
        return true
    }

    /// Yeterli tüy varsa harcar.
    public static func spend(_ cost: Int, from p: inout PlayerProgress) -> Bool {
        guard p.feathers >= cost else { return false }
        p.feathers -= cost
        return true
    }

    private static func updateStreak(_ p: inout PlayerProgress, day: DayKey) {
        guard p.lastPlayed != day else { return }
        p.streak = p.currentStreak(on: day) + 1
        p.bestStreak = max(p.bestStreak, p.streak)
        p.lastPlayed = day
    }

    /// Yeni en yüksek puansa true döner.
    private static func updateStats(_ s: inout Statistics, with r: GameResult) -> Bool {
        s.rounds += 1
        s.wins += r.won ? 1 : 0
        s.wordsFound += r.wordsFound
        s.bonusWords += r.bonusWords
        s.quizCorrect += r.correctAnswers
        s.perfectRounds += r.perfect ? 1 : 0
        s.hintlessWins += r.won && !r.usedHint ? 1 : 0
        s.hiddenWins += r.mode == .hidden && r.won ? 1 : 0
        s.battlesWon += r.mode == .battle && r.won ? 1 : 0
        s.searchesWon += r.mode == .search && r.won ? 1 : 0
        if r.mode == .chain { s.bestChain = max(s.bestChain, r.wordsFound) }
        if r.longestWord.count > s.longestWord.count { s.longestWord = r.longestWord }
        s.roundsByMode[r.mode.rawValue, default: 0] += 1
        let best = s.bestScore(of: r.mode)
        guard r.score > best else { return false }
        s.bestScores[r.mode.rawValue] = r.score
        return best > 0
    }
}
