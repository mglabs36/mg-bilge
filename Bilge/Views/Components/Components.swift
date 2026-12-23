import BilgeCore
import SwiftUI

/// Oyun içi para göstergesi.
struct FeatherBadge: View {
    let count: Int

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "leaf.fill").rotationEffect(.degrees(-20))
            Text("\(count)").monospacedDigit()
        }
        .font(.karo(.subheadline))
        .foregroundColor(.kehribarUstu)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.kehribar, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) tüy")
    }
}

/// İnce ilerleme çubuğu.
struct Bar: View {
    let fraction: Double
    var tint: Color = .turkuaz

    var body: some View {
        GeometryReader { geo in
            Capsule().fill(Color.cizgi)
                .overlay(alignment: .leading) {
                    Capsule().fill(tint).frame(width: geo.size.width * max(0, min(1, fraction)))
                }
        }
        .frame(height: 8)
        .animation(.easeOut(duration: 0.4), value: fraction)
        .accessibilityHidden(true)
    }
}

struct LevelBar: View {
    let level: LevelInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Seviye \(level.number)").font(.karo(.headline)).foregroundColor(.murekkep)
                Text(level.title).font(.subheadline).foregroundColor(.soluk)
                Spacer()
                Text("\(level.xpInLevel) / \(level.xpForNext) puan").font(.footnote).monospacedDigit().foregroundColor(.soluk)
            }
            Bar(fraction: level.fraction)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Süre çubuğu; son dörtte birde renk değiştirir.
struct TimerBar: View {
    @ObservedObject var timer: RoundTimer

    var body: some View {
        Bar(fraction: timer.fraction, tint: timer.fraction < 0.25 ? .mercan : .kobalt)
            .accessibilityElement()
            .accessibilityHidden(false)
            .accessibilityLabel("Kalan süre")
            .accessibilityValue("\(Int(timer.remaining.rounded(.up))) saniye")
    }
}

struct ToastView: View {
    let toast: Toast

    private var symbol: String {
        switch toast.style {
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    var body: some View {
        Label(toast.text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.zemin)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.murekkep, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 20)
            .accessibilityIdentifier("bildirim")
    }
}

private struct ToastModifier: ViewModifier {
    @EnvironmentObject private var app: AppModel

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let toast = app.toast {
                ToastView(toast: toast)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: app.toast)
    }
}

extension View {
    func toasts() -> some View { modifier(ToastModifier()) }
}

/// Oyunların ortak açılış paneli: kurallar, seçenekler ve başlama düğmesi.
struct StartPanel<Options: View>: View {
    let mode: GameMode
    let start: () -> Void
    @ViewBuilder let options: Options

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                RulesList(mode: mode)
                options
            }
            .padding(20)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            Button("Başla", action: start)
                .buttonStyle(PrimaryButtonStyle())
                .padding(20)
                .readableWidth()
                .accessibilityIdentifier("basla")
        }
    }
}

struct RulesList: View {
    let mode: GameMode

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(mode.rules, id: \.self) { rule in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Circle().fill(Color.turkuaz).frame(width: 8, height: 8).accessibilityHidden(true)
                    Text(rule).font(.body).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct DifficultyPicker: View {
    @Binding var level: Difficulty

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zorluk").font(.karo(.headline)).foregroundColor(.murekkep)
            Picker("Zorluk", selection: $level) {
                ForEach(Difficulty.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

/// Bir şey hazırlanamadığında gösterilen boş durum.
struct EmptyState: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundColor(.soluk)
            .multilineTextAlignment(.center)
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
