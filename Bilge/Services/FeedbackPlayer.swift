import AVFoundation
import UIKit

enum FeedbackEvent: String, CaseIterable {
    case tap = "dokunus", correct = "dogru", bonus = "bonus", wrong = "yanlis", win = "kazandin", levelUp = "seviye"
}

@MainActor
protocol FeedbackPlaying: AnyObject {
    var soundEnabled: Bool { get set }
    var hapticsEnabled: Bool { get set }
    func play(_ event: FeedbackEvent)
    /// Üç boyutlu dünyadaki çarpmalar; 0 ile 1 arası.
    func thump(_ strength: Double)
}

/// Ses efektleri ve titreşim. Sessiz tuşuna uyar, çalan müziği kesmez.
@MainActor
final class FeedbackPlayer: FeedbackPlaying {
    var soundEnabled = true
    var hapticsEnabled = true

    private var players: [FeedbackEvent: AVAudioPlayer] = [:]
    private let impact = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    func play(_ event: FeedbackEvent) {
        if soundEnabled { sound(event) }
        if hapticsEnabled { haptic(event) }
    }

    func thump(_ strength: Double) {
        guard hapticsEnabled else { return }
        if strength > 0.7 { heavy.impactOccurred() } else { impact.impactOccurred(intensity: strength) }
    }

    private func sound(_ event: FeedbackEvent) {
        if players.isEmpty { try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers) }
        if players[event] == nil, let url = Bundle.main.url(forResource: event.rawValue, withExtension: "wav") {
            players[event] = try? AVAudioPlayer(contentsOf: url)
        }
        // Ses açılamazsa oyun sessiz sürer; bu yüzden hata gösterilmez.
        guard let player = players[event] else { return }
        player.currentTime = 0
        player.play()
    }

    private func haptic(_ event: FeedbackEvent) {
        switch event {
        case .tap: impact.impactOccurred(intensity: 0.6)
        case .correct, .bonus: notification.notificationOccurred(.success)
        case .wrong: notification.notificationOccurred(.error)
        case .win, .levelUp: notification.notificationOccurred(.success)
        }
    }
}
