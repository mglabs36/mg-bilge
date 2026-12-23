import Foundation

public struct WordEntry: Hashable, Sendable {
    public let text: String
    public let category: WordCategory
    public let level: Difficulty
}

/// Yüklü bütün paketlerin birleşimi. Oluşturulduktan sonra değişmez; güncellemede yenisiyle değiştirilir.
public final class WordBank: Sendable {
    public let entries: [WordEntry]
    public let meanings: [Meaning]
    public let idioms: [Idiom]
    public let synonyms: [WordPair]
    public let antonyms: [WordPair]
    /// Günün kelimesi yalnızca temel paketten seçilir; böylece indirilen paketler ne olursa olsun herkeste aynıdır.
    let dailyWords: [String]

    private let index: [String: WordEntry]
    private let accepted: Set<String>
    private let guesses: Set<String>
    private let byInitial: [Character: [WordEntry]]
    private let byLength: [Int: [WordEntry]]
    private let meaningIndex: [String: Meaning]
    /// Harf Çemberi için harf sayımları önceden hazırlanmış kısa kelimeler.
    private let shortListed: [(entry: WordEntry, counts: LetterCounts)]
    private let shortExtra: [(word: String, counts: LetterCounts)]
    private static let wheelLengths = 3...7

    public init(packs: [ContentPack]) {
        var index: [String: WordEntry] = [:]
        var accepted = Set<String>(), guesses = Set<String>()
        var meanings: [String: Meaning] = [:], idioms: [String: Idiom] = [:]
        var synonyms = Set<WordPair>(), antonyms = Set<WordPair>()
        for pack in packs {
            for group in pack.words {
                for word in group.words.split(separator: " ").map(String.init) {
                    index[word] = WordEntry(text: word, category: group.category, level: group.level)
                }
            }
            accepted.formUnion((pack.accepted ?? "").split(separator: " ").map(String.init))
            guesses.formUnion((pack.guesses ?? "").split(separator: " ").map(String.init))
            pack.meanings.forEach { meanings[$0.word] = $0 }
            pack.idioms.forEach { idioms[$0.phrase] = $0 }
            synonyms.formUnion(pack.synonyms)
            antonyms.formUnion(pack.antonyms)
        }
        // Sıralama sabit olmalı: tohumlu üreteç aynı sırayla aynı sonucu verir.
        let entries = index.values.sorted { $0.text < $1.text }
        self.index = index
        self.entries = entries
        self.accepted = accepted
        self.guesses = guesses
        self.meaningIndex = meanings
        self.meanings = meanings.values.sorted { $0.word < $1.word }
        self.idioms = idioms.values.sorted { $0.phrase < $1.phrase }
        self.synonyms = synonyms.sorted { ($0.a, $0.b) < ($1.a, $1.b) }
        self.antonyms = antonyms.sorted { ($0.a, $0.b) < ($1.a, $1.b) }
        dailyWords = (packs.first?.words ?? []).filter { $0.category != .verb && $0.level <= .medium }
            .flatMap { $0.words.split(separator: " ").map(String.init) }.filter { $0.count == HiddenGame.length }.sorted()
        byInitial = Dictionary(grouping: entries) { $0.text.first ?? " " }
        byLength = Dictionary(grouping: entries) { $0.text.count }
        shortListed = entries.compactMap { entry in
            guard Self.wheelLengths.contains(entry.text.count) else { return nil }
            return LetterCounts(entry.text).map { (entry, $0) }
        }
        shortExtra = accepted.sorted().compactMap { word in
            guard Self.wheelLengths.contains(word.count), index[word] == nil else { return nil }
            return LetterCounts(word).map { (word, $0) }
        }
    }

    public func entry(_ word: String) -> WordEntry? { index[word] }
    public func meaning(of word: String) -> Meaning? { meaningIndex[word] }
    public func isWord(_ word: String) -> Bool { index[word] != nil || accepted.contains(word) }
    public func isGuessable(_ word: String) -> Bool { isWord(word) || guesses.contains(word) }
    public func words(startingWith letter: Character) -> [WordEntry] { byInitial[letter] ?? [] }
    public func words(length: Int) -> [WordEntry] { byLength[length] ?? [] }

    /// Verilen harflerle yazılabilen, listedeki kelimeler.
    public func entries(formableFrom letters: String) -> [WordEntry] {
        guard let bag = LetterCounts(letters) else { return [] }
        return shortListed.filter { bag.canForm($0.counts) }.map(\.entry)
    }

    /// Verilen harflerle yazılabilen ek geçerli kelimeler.
    func extraWords(formableFrom letters: String) -> [String] {
        guard let bag = LetterCounts(letters) else { return [] }
        return shortExtra.filter { bag.canForm($0.counts) }.map(\.word)
    }
}
