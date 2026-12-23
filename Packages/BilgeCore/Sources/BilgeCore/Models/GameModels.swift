import Foundation

public enum GameMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case wheel, hidden, quiz, chain, match

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .wheel: return "Harf Çemberi"
        case .hidden: return "Gizli Kelime"
        case .quiz: return "Bilgi Turu"
        case .chain: return "Kelime Zinciri"
        case .match: return "Eşleştirme"
        }
    }

    public var summary: String {
        switch self {
        case .wheel: return "Harfleri birleştir, bütün kelimeleri bul"
        case .hidden: return "Beş harfli kelimeyi altı denemede çöz"
        case .quiz: return "Tanım, deyim, eş ve zıt anlam soruları"
        case .chain: return "Son harften yeni kelime türet"
        case .match: return "Eş ve zıt anlamlıları buluştur"
        }
    }

    public var rules: [String] {
        switch self {
        case .wheel:
            return ["Parmağını harflerin üzerinde kaydırarak ya da harflere tek tek dokunarak kelime kur.",
                    "Boş kutuların hepsini doldurunca bölüm biter.",
                    "Listede olmayan geçerli kelimeler bonus tüy kazandırır."]
        case .hidden:
            return ["Beş harfli gizli kelimeyi en çok altı tahminde bul.",
                    "Yeşil: harf doğru yerde. Kesik çizgili sarı: harf var ama yeri başka. Gri: harf yok.",
                    "Günün kelimesi herkeste aynıdır. İstediğin kadar da alıştırma yapabilirsin."]
        case .quiz:
            return ["On soru gelir: tanımdan kelime, deyimin anlamı, eş ve zıt anlam. Karışık oynayabilir ya da tek bir konu seçebilirsin.",
                    "Art arda doğru yanıtlar puanını katlar.",
                    "Süre baskısı istemiyorsan Ayarlar'dan kapatabilirsin."]
        case .chain:
            return ["Bilge bir kelime söyler; sen onun son harfiyle başlayan bir kelime yaz.",
                    "Kelime ğ ile bitiyorsa ondan önceki harf geçerlidir.",
                    "Aynı kelime iki kez kullanılamaz. Her turda süre biraz kısalır."]
        case .match:
            return ["Soldaki kelimeye, sonra sağdaki karşılığına dokun.",
                    "Başlıkta eş mi zıt mı arandığı yazar.",
                    "Yanlış eşleştirme puan düşürür."]
        }
    }
}

public enum HintCost {
    public static let revealLetter = 10
    public static let fiftyFifty = 8
    public static let suggestWord = 12
    public static let matchPair = 8
}

/// Biten bir turun özeti; ilerleme, görev ve başarımlar yalnızca bundan hesaplanır.
public struct GameResult: Equatable, Sendable {
    public var mode: GameMode
    public var score: Int
    public var won: Bool
    public var wordsFound: Int
    public var correctAnswers: Int
    public var bonusWords: Int
    public var longestWord: String
    public var usedHint: Bool
    public var perfect: Bool
    public var isDaily: Bool

    public init(mode: GameMode, score: Int, won: Bool, wordsFound: Int = 0, correctAnswers: Int = 0, bonusWords: Int = 0,
                longestWord: String = "", usedHint: Bool = false, perfect: Bool = false, isDaily: Bool = false) {
        self.mode = mode; self.score = score; self.won = won; self.wordsFound = wordsFound
        self.correctAnswers = correctAnswers; self.bonusWords = bonusWords; self.longestWord = longestWord
        self.usedHint = usedHint; self.perfect = perfect; self.isDaily = isDaily
    }
}
