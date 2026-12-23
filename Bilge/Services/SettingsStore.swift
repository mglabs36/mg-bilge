import SwiftUI

enum ThemeChoice: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "Sistem"
        case .light: return "Açık"
        case .dark: return "Koyu"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Ayarlar menüsündeki tercihler; UserDefaults'ta saklanır.
@MainActor
final class SettingsStore: ObservableObject {
    @Published var theme: ThemeChoice { didSet { defaults.set(theme.rawValue, forKey: Key.theme) } }
    @Published var sound: Bool { didSet { defaults.set(sound, forKey: Key.sound); feedback.soundEnabled = sound } }
    @Published var haptics: Bool { didSet { defaults.set(haptics, forKey: Key.haptics); feedback.hapticsEnabled = haptics } }
    /// Kapalıyken Bilgi Turu, Şimşek Turu ve Kelime Zinciri süresiz oynanır.
    @Published var timed: Bool { didSet { defaults.set(timed, forKey: Key.timed) } }

    @Published var reminder: Bool { didSet { defaults.set(reminder, forKey: Key.reminder) } }
    /// Gece yarısından beri geçen dakika.
    @Published var reminderMinutes: Int { didSet { defaults.set(reminderMinutes, forKey: Key.reminderMinutes) } }

    @Published var tutorialDone: Bool { didSet { defaults.set(tutorialDone, forKey: Key.tutorial) } }

    private enum Key {
        static let theme = "tema", sound = "ses", haptics = "titresim", timed = "sureli", tutorial = "egitimBitti",
                   reminder = "hatirlatma", reminderMinutes = "hatirlatmaSaati"
    }

    private let defaults: UserDefaults
    private let feedback: FeedbackPlaying

    init(defaults: UserDefaults, feedback: FeedbackPlaying) {
        self.defaults = defaults
        self.feedback = feedback
        defaults.register(defaults: [Key.sound: true, Key.haptics: true, Key.timed: true, Key.reminderMinutes: 20 * 60])
        theme = ThemeChoice(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .system
        sound = defaults.bool(forKey: Key.sound)
        haptics = defaults.bool(forKey: Key.haptics)
        timed = defaults.bool(forKey: Key.timed)
        reminder = defaults.bool(forKey: Key.reminder)
        reminderMinutes = defaults.integer(forKey: Key.reminderMinutes)
        tutorialDone = defaults.bool(forKey: Key.tutorial)
        feedback.soundEnabled = sound
        feedback.hapticsEnabled = haptics
    }
}
