import Foundation

/// Türkçe harf kuralları. Sistem dili ne olursa olsun i/İ ve ı/I doğru dönüşür.
public enum Turkish {
    public static let locale = Locale(identifier: "tr_TR")
    public static let alphabet: [Character] = Array("abcçdefgğhıijklmnoöprsştuüvyz")
    public static let keyboardRows: [[Character]] = [Array("ertyuıopğü"), Array("asdfghjklşi"), Array("zcvbnmöç")]

    private static let indices = Dictionary(uniqueKeysWithValues: alphabet.enumerated().map { ($1, $0) })

    public static func upper(_ text: String) -> String { text.uppercased(with: locale) }
    public static func upper(_ letter: Character) -> String { upper(String(letter)) }
    public static func lower(_ text: String) -> String { text.lowercased(with: locale) }

    /// Kullanıcı girdisini sözlükte aranacak biçime getirir.
    public static func normalize(_ text: String) -> String {
        lower(text.trimmingCharacters(in: .whitespacesAndNewlines)).precomposedStringWithCanonicalMapping
    }

    public static func index(of letter: Character) -> Int? { indices[letter] }
    public static func isPlayable(_ word: String) -> Bool { !word.isEmpty && word.allSatisfy { indices[$0] != nil } }
}

/// Bir kelimedeki harflerin adetleri; "bu harflerle şu kelime yazılır mı" sorusunu hızlı yanıtlar.
struct LetterCounts: Sendable {
    private var counts = [UInt8](repeating: 0, count: Turkish.alphabet.count)

    init?(_ word: String) {
        for letter in word {
            guard let i = Turkish.index(of: letter) else { return nil }
            counts[i] += 1
        }
    }

    func canForm(_ other: LetterCounts) -> Bool {
        for i in counts.indices where other.counts[i] > counts[i] { return false }
        return true
    }
}
