import Foundation

public struct Foe: Equatable, Sendable {
    /// Düşmanın harflere yaptığı oyun.
    public enum Trick: CaseIterable, Sendable { case lock, fog, armor, burn }

    public let id: String
    public let name: String
    public let threat: String
    public let tricks: [Trick]
}

public struct BattleStage: Equatable, Sendable {
    public let number: Int
    public let region: String
    public let foe: Foe
    public let health: Int
    public let attack: Int
    public let isBoss: Bool
}

/// Beş bölgeli sefer. Yirmi durak bitince aynı yol daha güçlü düşmanlarla sürer.
public enum Campaign {
    public static let stagesPerRegion = 4
    public static let regions: [(name: String, foe: Foe)] = [
        ("Harf Ovası", Foe(id: "hirsiz", name: "Harf Hırsızı", threat: "Harflerini kilitler", tricks: [.lock])),
        ("Sis Vadisi", Foe(id: "cin", name: "Sis Cini", threat: "Harflerini sisle örter", tricks: [.fog])),
        ("Taş Geçidi", Foe(id: "dev", name: "Taş Dev", threat: "Üç harfli kelime ona işlemez", tricks: [.armor])),
        ("Ateş Dağı", Foe(id: "ejder", name: "Kül Ejderi", threat: "Harflerini tutuşturur", tricks: [.burn])),
        ("Kara Kale", Foe(id: "han", name: "Kara Han", threat: "Bütün oyunları bilir", tricks: Foe.Trick.allCases.filter { $0 != .armor }))
    ]
    public static var length: Int { regions.count * stagesPerRegion }

    public static func stage(_ number: Int) -> BattleStage {
        let n = max(1, number)
        let region = regions[(n - 1) / stagesPerRegion % regions.count]
        let isBoss = n % stagesPerRegion == 0
        let health = Double(34 + n * 7) * (isBoss ? 1.3 : 1)
        return BattleStage(number: n, region: region.name, foe: region.foe, health: Int(health), attack: 6 + n * 2 / 5, isBoss: isBoss)
    }
}

/// Harflerden kelime kurup düşmana vurulan savaş.
public struct BattleGame: Equatable, Sendable {
    public struct Tile: Equatable, Identifiable, Sendable {
        public let id: Int
        public internal(set) var letter: Character
        /// Kalan tur; sıfırsa etki yok.
        public internal(set) var locked = 0
        public internal(set) var fogged = 0
        public internal(set) var burning = 0
    }

    /// Bir hamlede olanlar; ekran bunları sırayla canlandırır.
    public struct Turn: Equatable, Sendable {
        public var word = ""
        public var damage = 0
        public var counter = 0
        public var burn = 0
        public var trick: Foe.Trick?

        public init(word: String = "", damage: Int = 0) { self.word = word; self.damage = damage }
    }

    public enum Refusal: LocalizedError, Equatable {
        case tooShort, unknown, repeated, armored
        public var errorDescription: String? {
            switch self {
            case .tooShort: return "En az üç harf seç."
            case .unknown: return "Bu kelime sözlükte yok."
            case .repeated: return "Bu kelimeyle zaten vurdun."
            case .armored: return "Taş Dev'e en az dört harfli kelime gerek."
            }
        }
    }

    public static let tileCount = 12
    public static let maxHealth = 100
    public static let wisdomGoal = 3
    private static let burnDamage = 7

    public let stage: BattleStage
    public private(set) var tiles: [Tile] = []
    public private(set) var health = BattleGame.maxHealth
    public private(set) var foeHealth: Int
    /// Dört ve daha uzun kelimeler doldurur; dolunca Bilgelik Vuruşu yapılır.
    public private(set) var wisdom = 0
    public private(set) var words: [String] = []
    public private(set) var usedHint = false
    private let bank: WordBank

    public init(stage: BattleStage, bank: WordBank, using rng: inout some RandomNumberGenerator) {
        self.stage = stage
        self.bank = bank
        foeHealth = stage.health
        tiles = (0..<Self.tileCount).map { Tile(id: $0, letter: "a") }
        redraw(Array(tiles.indices), using: &rng)
    }

    public static func == (a: BattleGame, b: BattleGame) -> Bool {
        a.stage == b.stage && a.tiles == b.tiles && a.health == b.health && a.foeHealth == b.foeHealth && a.wisdom == b.wisdom && a.words == b.words
    }

    public var isWon: Bool { foeHealth <= 0 }
    public var isOver: Bool { isWon || health <= 0 }
    public var canStrike: Bool { wisdom >= Self.wisdomGoal && !isOver }

    public static func damage(of word: String) -> Int {
        let base = [3: 8, 4: 14, 5: 22, 6: 32, 7: 44][word.count] ?? (word.count > 7 ? 44 + (word.count - 7) * 12 : 0)
        return base + word.filter { "jfğvpöçh".contains($0) }.count * 3
    }

    public func word(_ ids: [Int]) -> String { String(ids.compactMap { id in tiles.first { $0.id == id }?.letter }) }

    /// Seçilen harflerle vurur, sonra düşman karşılık verir.
    public mutating func attack(with ids: [Int], using rng: inout some RandomNumberGenerator) throws -> Turn {
        let word = word(ids)
        guard word.count >= 3 else { throw Refusal.tooShort }
        guard bank.isWord(word) else { throw Refusal.unknown }
        guard !words.contains(word) else { throw Refusal.repeated }
        if stage.foe.tricks.contains(.armor), word.count < 4 { throw Refusal.armored }
        var turn = Turn(word: word, damage: Self.damage(of: word))
        words.append(word)
        foeHealth = max(0, foeHealth - turn.damage)
        if word.count >= 4 { wisdom = min(Self.wisdomGoal, wisdom + 1) }
        redraw(tiles.indices.filter { ids.contains(tiles[$0].id) }, using: &rng)
        if !isWon { foeTurn(&turn, using: &rng) }
        return turn
    }

    /// Harfleri değiştirir; düşmana bir vuruş hakkı verir.
    public mutating func reshuffle(using rng: inout some RandomNumberGenerator) -> Turn {
        var turn = Turn()
        redraw(Array(tiles.indices), using: &rng)
        foeTurn(&turn, using: &rng)
        return turn
    }

    /// Bilgelik Vuruşu: soru doğru bilinirse büyük hasar ve şifa, yanlışsa yalnızca küçük bir darbe.
    public mutating func strike(isCorrect: Bool) -> Int {
        guard canStrike else { return 0 }
        wisdom = 0
        let damage = isCorrect ? 30 + stage.number : 8
        foeHealth = max(0, foeHealth - damage)
        if isCorrect { health = min(Self.maxHealth, health + 25) }
        return damage
    }

    /// Kullanılabilir harflerle yazılabilen güçlü bir kelimenin karoları.
    public mutating func suggestion() -> [Int]? {
        guard let word = playable().filter({ !words.contains($0) }).max(by: { ($0.count, $1) < ($1.count, $0) }) else { return nil }
        usedHint = true
        var left = tiles.filter { $0.locked == 0 }
        return word.compactMap { letter in left.firstIndex { $0.letter == letter }.map { left.remove(at: $0).id } }
    }

    private func playable() -> [String] {
        let least = stage.foe.tricks.contains(.armor) ? 4 : 3
        return bank.entries(formableFrom: String(tiles.filter { $0.locked == 0 }.map(\.letter)))
            .filter { $0.level <= .medium && $0.text.count >= least }.map(\.text)
    }

    private mutating func foeTurn(_ turn: inout Turn, using rng: inout some RandomNumberGenerator) {
        for i in tiles.indices {
            tiles[i].locked = max(0, tiles[i].locked - 1)
            tiles[i].fogged = max(0, tiles[i].fogged - 1)
            if tiles[i].burning > 0 {
                tiles[i].burning -= 1
                if tiles[i].burning == 0 { turn.burn += Self.burnDamage }
            }
        }
        turn.counter = stage.attack + (stage.isBoss ? 2 : 0)
        health = max(0, health - turn.counter - turn.burn)
        // Oyunlar her iki turda bir gelir ki oyuncu nefes alsın.
        guard words.count % 2 == 1, let trick = stage.foe.tricks.randomElement(using: &rng), trick != .armor else { return }
        turn.trick = trick
        let count = stage.isBoss ? 3 : 2
        for i in tiles.indices.filter({ tiles[$0].locked + tiles[$0].fogged + tiles[$0].burning == 0 }).shuffled(using: &rng).prefix(count) {
            switch trick {
            case .lock: tiles[i].locked = 2
            case .fog: tiles[i].fogged = 3
            case .burn: tiles[i].burning = 3
            case .armor: break
            }
        }
        if playable().count < 3 { for i in tiles.indices { tiles[i].locked = 0 } }
    }

    // MARK: Harf çekme

    private static let weights: [(Character, Int)] = [
        ("a", 120), ("e", 95), ("i", 80), ("n", 70), ("r", 70), ("l", 62), ("ı", 50), ("k", 55), ("d", 40), ("t", 42), ("m", 40), ("s", 36), ("u", 34),
        ("y", 32), ("b", 30), ("o", 28), ("ü", 20), ("ş", 20), ("z", 16), ("g", 15), ("ç", 13), ("h", 12), ("v", 11), ("c", 11), ("ö", 9), ("p", 11), ("f", 6), ("ğ", 5)
    ]
    private static let vowels: Set<Character> = ["a", "e", "ı", "i", "o", "ö", "u", "ü"]

    /// Seçili karolara yeni harf koyar; elde yeterince kelime kalana kadar dener.
    private mutating func redraw(_ indices: [Int], using rng: inout some RandomNumberGenerator) {
        let total = Self.weights.reduce(0) { $0 + $1.1 }
        for i in indices { tiles[i] = Tile(id: tiles[i].id, letter: tiles[i].letter) }
        for attempt in 0..<60 {
            // Uzun süre tutmazsa bütün el yenilenir.
            for i in attempt < 30 ? indices : Array(tiles.indices) {
                var pick = Int.random(in: 0..<total, using: &rng)
                tiles[i].letter = Self.weights.first { pick -= $0.1; return pick < 0 }?.0 ?? "a"
            }
            let vowelCount = tiles.filter { Self.vowels.contains($0.letter) }.count
            let options = playable().filter { !words.contains($0) }
            if (4...7).contains(vowelCount), options.count >= 12, options.contains(where: { $0.count >= 5 }) { return }
        }
    }

    public var result: GameResult {
        let score = isWon ? 60 + stage.number * 6 + health / 2 + (stage.isBoss ? 60 : 0) : words.reduce(0) { $0 + $1.count * 2 }
        return GameResult(mode: .battle, score: score, won: isWon, wordsFound: words.count, longestWord: words.max { $0.count < $1.count } ?? "",
                          usedHint: usedHint, perfect: isWon && health >= 60 && !usedHint, stage: stage.number)
    }
}
