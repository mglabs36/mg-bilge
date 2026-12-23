import Foundation

/// "2026-12-23" biçiminde gün anahtarı; günlük görev, seri ve günün kelimesi bununla izlenir.
public struct DayKey: Codable, Hashable, Sendable, CustomStringConvertible {
    public let description: String

    public init(_ date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        description = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Bu günün hemen ardından gelen gün `other` mı?
    public func isYesterday(of other: DayKey) -> Bool {
        guard let mine = days, let theirs = other.days else { return false }
        return theirs - mine == 1
    }

    /// Aralıklı tekrar hesabı için gün sayısı.
    var number: Int { days ?? 0 }

    /// Sabit bir başlangıca göre gün sayısı (UTC, yaz saatinden etkilenmez).
    private var days: Int? {
        let p = description.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        guard let date = calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) else { return nil }
        return Int((date.timeIntervalSince1970 / 86_400).rounded())
    }
}
