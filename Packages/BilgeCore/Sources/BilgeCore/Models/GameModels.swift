import Foundation

public enum GameMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case battle, wheel, hidden, quiz, search, lightning, chain, match

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .wheel: return "Harf Çemberi"
        case .hidden: return "Gizli Kelime"
        case .quiz: return "Bilgi Turu"
        case .chain: return "Kelime Zinciri"
        case .match: return "Eşleştirme"
        case .battle: return "Söz Savaşı"
        case .search: return "Kelime Avı"
        case .lightning: return "Şimşek Turu"
        }
    }

    public var summary: String {
        switch self {
        case .wheel: return "Harfleri birleştir, bütün kelimeleri bul"
        case .hidden: return "Beş harfli kelimeyi altı denemede çöz"
        case .quiz: return "Tanım, deyim, eş ve zıt anlam soruları"
        case .chain: return "Son harften yeni kelime türet"
        case .match: return "Eş ve zıt anlamlıları buluştur"
        case .battle: return "Kelime kur, düşmana vur, Kara Kale'ye yürü"
        case .search: return "Harf tablosunda gizlenen kelimeleri bul"
        case .lightning: return "60 saniye: doğru mu, yanlış mı?"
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
        case .battle:
            return ["Harflere dokunup kelime kur ve Vur'a bas. Uzun kelime daha sert vurur.",
                    "Her hamleden sonra düşman karşılık verir. Kimi harflerini kilitler, kimi sisler, kimi yakar.",
                    "Dört ve daha uzun kelimeler Bilgelik göstergesini doldurur. Dolunca bir soru gelir: bilirsen büyük vuruş ve şifa."]
        case .search:
            return ["Kelimenin ilk harfinden son harfine parmağını kaydır.",
                    "Kolayda kelimeler yatay ve dikey, ortada çapraz, zorda ters de durabilir.",
                    "Bulduğun kelimenin anlamı ekranda belirir."]
        case .lightning:
            return ["Söylenen doğruysa Doğru'ya, değilse Yanlış'a bas.",
                    "Art arda bildikçe puanın katlanır.",
                    "Her yanlış üç saniye götürür. Yanlışların deftere yazılır."]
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
    public static let battleWord = 10
    public static let searchWord = 8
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
    /// Söz Savaşı'nda oynanan durak.
    public var stage: Int

    public init(mode: GameMode, score: Int, won: Bool, wordsFound: Int = 0, correctAnswers: Int = 0, bonusWords: Int = 0,
                longestWord: String = "", usedHint: Bool = false, perfect: Bool = false, isDaily: Bool = false, stage: Int = 0) {
        self.stage = stage
        self.mode = mode; self.score = score; self.won = won; self.wordsFound = wordsFound
        self.correctAnswers = correctAnswers; self.bonusWords = bonusWords; self.longestWord = longestWord
        self.usedHint = usedHint; self.perfect = perfect; self.isDaily = isDaily
    }
}
