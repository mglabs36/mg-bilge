import UserNotifications

/// Günlük hatırlatma: her gün için ayrı bir söz, seçilen saatte telefonun kendisi gösterir.
enum ReminderService {
    private static let lines = [
        "Kılıcını kuşan. Günün kelimesi seni bekliyor.",
        "Bir kelime öğren, bir kapı aç.",
        "Defterindeki kelimeler tekrar istiyor.",
        "Harf Hırsızı yine yollarda. Yetiş!",
        "Serini bozma, üç dakikan yeter.",
        "Bugünün görevleri hazır. Tüyler seni bekliyor.",
        "Kara Kale'ye bir durak daha yaklaş."
    ]
    private static var identifiers: [String] { lines.indices.map { "hatirlatma-\($0)" } }

    /// İzin verilmediyse false döner.
    static func schedule(minutes: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        cancel()
        for (i, line) in lines.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = "Bilge"
            content.body = line
            content.sound = .default
            let when = DateComponents(hour: minutes / 60, minute: minutes % 60, weekday: i + 1)
            try? await center.add(UNNotificationRequest(identifier: "hatirlatma-\(i)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
        }
        return true
    }

    static func cancel() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers) }
}
