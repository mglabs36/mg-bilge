import Foundation

public struct Achievement: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let symbol: String
    public let target: Int
    public let reward: Int
    let value: @Sendable (PlayerProgress) -> Int

    /// Hedefe göre ilerleme; hedefi aşmaz.
    public func progress(in p: PlayerProgress) -> Int { min(target, value(p)) }

    public static let all: [Achievement] = [
        .init(id: "ilk-adim", title: "İlk Adım", detail: "İlk turunu tamamla", symbol: "figure.walk", target: 1, reward: 10) { $0.stats.rounds },
        .init(id: "kelime-100", title: "Kelime Avcısı", detail: "100 kelime bul", symbol: "text.magnifyingglass", target: 100, reward: 30) { $0.stats.wordsFound },
        .init(id: "kelime-1000", title: "Söz Hazinesi", detail: "1.000 kelime bul", symbol: "books.vertical", target: 1_000, reward: 100) { $0.stats.wordsFound },
        .init(id: "bonus-25", title: "Keskin Göz", detail: "25 bonus kelime yakala", symbol: "eye", target: 25, reward: 30) { $0.stats.bonusWords },
        .init(id: "bolum-10", title: "Çember Çırağı", detail: "Harf Çemberi'nde 10 bölüm bitir", symbol: "circle.dotted", target: 10, reward: 30) { $0.wheelLevel - 1 },
        .init(id: "bolum-50", title: "Çember Ustası", detail: "Harf Çemberi'nde 50 bölüm bitir", symbol: "circle.hexagongrid", target: 50, reward: 100) { $0.wheelLevel - 1 },
        .init(id: "gizli-10", title: "Şifre Çözücü", detail: "10 gizli kelimeyi çöz", symbol: "lock.open", target: 10, reward: 40) { $0.stats.hiddenWins },
        .init(id: "bilgi-100", title: "Ayaklı Sözlük", detail: "Bilgi Turu'nda 100 doğru yanıt ver", symbol: "character.book.closed", target: 100, reward: 50) { $0.stats.quizCorrect },
        .init(id: "zincir-15", title: "Zincirin Halkası", detail: "Tek zincirde 15 kelime söyle", symbol: "link", target: 15, reward: 40) { $0.stats.bestChain },
        .init(id: "uzun-kelime", title: "Uzun Soluk", detail: "9 harfli bir kelime bul", symbol: "ruler", target: 9, reward: 30) { $0.stats.longestWord.count },
        .init(id: "kusursuz-10", title: "Kusursuz", detail: "10 turu hatasız bitir", symbol: "checkmark.seal", target: 10, reward: 50) { $0.stats.perfectRounds },
        .init(id: "ipucusuz-25", title: "Kendi Gücümle", detail: "25 turu ipucu almadan kazan", symbol: "lightbulb.slash", target: 25, reward: 60) { $0.stats.hintlessWins },
        .init(id: "seri-7", title: "Bir Hafta", detail: "7 gün üst üste oyna", symbol: "flame", target: 7, reward: 50) { $0.bestStreak },
        .init(id: "seri-30", title: "Bir Ay", detail: "30 gün üst üste oyna", symbol: "calendar", target: 30, reward: 200) { $0.bestStreak },
        .init(id: "gorev-30", title: "Görevine Sadık", detail: "30 günlük görev tamamla", symbol: "checklist", target: 30, reward: 60) { $0.stats.questsCompleted },
        .init(id: "savas-1", title: "İlk Zafer", detail: "Söz Savaşı'nda bir düşman yen", symbol: "shield.fill", target: 1, reward: 20) { $0.stats.battlesWon },
        .init(id: "sefer-bitti", title: "Kara Kale Düştü", detail: "Seferi sonuna kadar götür", symbol: "crown.fill", target: 20, reward: 250) { $0.campaign },
        .init(id: "av-10", title: "Usta Avcı", detail: "Kelime Avı'nda 10 tablo bitir", symbol: "scope", target: 10, reward: 40) { $0.stats.searchesWon },
        .init(id: "defter-25", title: "Unutmayan", detail: "Defterden 25 kart öğren", symbol: "book.closed.fill", target: 25, reward: 80) { $0.notebook.learned },
        .init(id: "her-mod", title: "Meraklı Zihin", detail: "Bütün modları oyna", symbol: "square.grid.2x2", target: GameMode.allCases.count, reward: 30) { p in
            GameMode.allCases.filter { p.stats.rounds(of: $0) > 0 }.count
        }
    ]
}
