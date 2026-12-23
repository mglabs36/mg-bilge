import Foundation

public enum WordCategory: String, Codable, CaseIterable, Sendable {
    case noun = "isim", verb = "fiil", adjective = "sifat", adverb = "zarf", idiom = "deyim"

    public var title: String {
        switch self {
        case .noun: return "İsim"
        case .verb: return "Fiil"
        case .adjective: return "Sıfat"
        case .adverb: return "Zarf"
        case .idiom: return "Deyim"
        }
    }
}

public enum Difficulty: Int, Codable, CaseIterable, Comparable, Sendable {
    case easy = 1, medium, hard

    public static func < (a: Difficulty, b: Difficulty) -> Bool { a.rawValue < b.rawValue }

    public var title: String {
        switch self {
        case .easy: return "Kolay"
        case .medium: return "Orta"
        case .hard: return "Zor"
        }
    }
}

public struct Meaning: Codable, Hashable, Sendable {
    public let word: String
    public let category: WordCategory
    public let level: Difficulty
    public let text: String

    public init(word: String, category: WordCategory, level: Difficulty, text: String) {
        self.word = word; self.category = category; self.level = level; self.text = text
    }
}

public struct Idiom: Codable, Hashable, Sendable {
    public let phrase: String
    public let level: Difficulty
    public let meaning: String

    public init(phrase: String, level: Difficulty, meaning: String) {
        self.phrase = phrase; self.level = level; self.meaning = meaning
    }
}

public struct WordPair: Codable, Hashable, Sendable {
    public let a: String
    public let b: String

    public init(_ a: String, _ b: String) { self.a = a; self.b = b }
    public func contains(_ word: String) -> Bool { a == word || b == word }
}

/// Uygulamayla gelen ya da sonradan indirilen kelime paketi.
public struct ContentPack: Codable, Sendable {
    public struct WordGroup: Codable, Sendable {
        public let category: WordCategory
        public let level: Difficulty
        /// Boşlukla ayrılmış kelimeler (dosyayı küçük tutar).
        public let words: String

        public init(category: WordCategory, level: Difficulty, words: String) {
            self.category = category; self.level = level; self.words = words
        }
    }

    public static let supportedSchema = 1

    public let schema: Int
    public let id: String
    public let version: Int
    public let title: String
    public let words: [WordGroup]
    public let meanings: [Meaning]
    public let idioms: [Idiom]
    public let synonyms: [WordPair]
    public let antonyms: [WordPair]
    /// Oyunun sormadığı ama geçerli saydığı kelimeler.
    public let accepted: String?
    /// Yalnızca Gizli Kelime'de tahmin edilebilen çekimli biçimler.
    public let guesses: String?
    /// Listelerde gösterilen SF simgesi.
    public let symbol: String?

    public init(schema: Int = ContentPack.supportedSchema, id: String, version: Int = 1, title: String,
                words: [WordGroup] = [], meanings: [Meaning] = [], idioms: [Idiom] = [],
                synonyms: [WordPair] = [], antonyms: [WordPair] = [], accepted: String? = nil, guesses: String? = nil, symbol: String? = nil) {
        self.symbol = symbol
        self.schema = schema; self.id = id; self.version = version; self.title = title
        self.words = words; self.meanings = meanings; self.idioms = idioms
        self.synonyms = synonyms; self.antonyms = antonyms
        self.accepted = accepted; self.guesses = guesses
    }

    /// Dosyayı çözer ve oyunu bozabilecek içerik varsa reddeder.
    public static func decode(_ data: Data) throws -> ContentPack {
        let pack: ContentPack
        do { pack = try JSONDecoder().decode(ContentPack.self, from: data) } catch { throw ContentError.unreadable }
        try pack.validate()
        return pack
    }

    public func validate() throws {
        guard schema == Self.supportedSchema else { throw ContentError.unsupportedSchema(schema) }
        guard Self.isValidID(id), version > 0, !title.isEmpty, title.count <= 60 else { throw ContentError.invalid("kimlik") }
        for group in words {
            for word in group.words.split(separator: " ") where word.count < 2 || word.count > 15 || !Turkish.isPlayable(String(word)) {
                throw ContentError.invalid("kelime: \(word.prefix(20))")
            }
        }
        let texts = meanings.flatMap { [$0.word, $0.text] } + idioms.flatMap { [$0.phrase, $0.meaning] }
            + (synonyms + antonyms).flatMap { [$0.a, $0.b] }
        guard texts.allSatisfy({ !$0.isEmpty && $0.count <= 240 }) else { throw ContentError.invalid("metin") }
        guard !(words.isEmpty && meanings.isEmpty && idioms.isEmpty) else { throw ContentError.invalid("boş paket") }
    }

    /// Kimlik dosya adında kullanıldığı için yalnızca küçük harf, rakam ve tire içerebilir.
    public static func isValidID(_ id: String) -> Bool {
        id.range(of: "^[a-z0-9-]{1,40}$", options: .regularExpression) != nil
    }
}

public enum ContentError: LocalizedError, Equatable {
    case unreadable, unsupportedSchema(Int), invalid(String), missingBase

    public var errorDescription: String? {
        switch self {
        case .unreadable: return "İçerik dosyası okunamadı."
        case .unsupportedSchema: return "Bu içerik uygulamanın daha yeni bir sürümünü gerektiriyor."
        case .invalid(let what): return "İçerik dosyasında hata var (\(what))."
        case .missingBase: return "Oyunun kelime dosyası bulunamadı. Uygulamayı yeniden yüklemek sorunu çözer."
        }
    }
}
