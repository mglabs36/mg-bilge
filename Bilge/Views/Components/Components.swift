import BilgeCore
import SwiftUI

/// Oyun içi para göstergesi; değişince zıplar.
struct FeatherBadge: View {
    let count: Int
    @State private var isPopping = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "leaf.fill").rotationEffect(.degrees(-20))
            Text("\(count)").monospacedDigit()
        }
        .font(.karo(.subheadline))
        .foregroundColor(.kehribarUstu)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.kehribar, in: Capsule())
        .scaleEffect(isPopping ? 1.2 : 1)
        .onChange(of: count) { _ in
            withAnimation(.spring(response: 0.2, dampingFraction: 0.4)) { isPopping = true }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.5).delay(0.18)) { isPopping = false }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) tüy")
    }
}

/// Dolu ilerleme çubuğu.
struct Bar: View {
    let fraction: Double
    var tint: Color = .ana
    var track: Color = .cizgi
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            let filled = geo.size.width * CGFloat(max(0, min(1, fraction)))
            Capsule().fill(track)
                .overlay(alignment: .leading) {
                    Capsule().fill(tint)
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.3)).frame(height: 3).padding(.horizontal, 5).padding(.top, 2) }
                        .frame(width: fraction > 0 ? max(height, filled) : 0)
                }
        }
        .frame(height: height)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: fraction)
        .accessibilityHidden(true)
    }
}

/// Seviye numarasını çevreleyen halka.
struct LevelRing: View {
    let level: LevelInfo
    var size: CGFloat = 46
    var text: Color = .white
    var track: Color = .white.opacity(0.25)

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: size * 0.11)
            Circle().trim(from: 0, to: max(0.02, level.fraction))
                .stroke(Color.kehribar, style: StrokeStyle(lineWidth: size * 0.11, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.8, dampingFraction: 0.8), value: level.fraction)
            Text("\(level.number)").font(.system(size: size * 0.42, weight: .heavy, design: .rounded)).foregroundColor(text)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Seviye \(level.number), \(level.title)")
    }
}

struct LevelBar: View {
    let level: LevelInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Seviye \(level.number)").font(.karo(.headline)).foregroundColor(.murekkep)
                Text(level.title).font(.subheadline.weight(.semibold)).foregroundColor(.soluk)
                Spacer()
                Text("\(level.xpInLevel) / \(level.xpForNext)").font(.footnote.weight(.semibold)).monospacedDigit().foregroundColor(.soluk)
            }
            Bar(fraction: level.fraction, tint: .kehribar)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Süre çubuğu; son dörtte birde renk değiştirir.
struct TimerBar: View {
    @ObservedObject var timer: RoundTimer

    var body: some View {
        Bar(fraction: timer.fraction, tint: timer.fraction < 0.25 ? Color(hex: 0xFF8F73) : .kehribar, track: .black.opacity(0.25), height: 12)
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
            .font(.subheadline.weight(.bold))
            .foregroundColor(.zemin)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .background(Color.murekkep, in: Layout.shape(16))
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
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: app.toast)
    }
}

extension View {
    func toasts() -> some View { modifier(ToastModifier()) }
}

/// Oyunların ortak açılışı: Bilge kuralları anlatır, oyuncu seçimini yapıp başlar.
struct StartPanel<Options: View>: View {
    let mode: GameMode
    let start: () -> Void
    @ViewBuilder let options: Options

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                MagicBookView(size: 150).padding(.bottom, -14).zIndex(1).entrance(0)
                VStack(alignment: .leading, spacing: 22) {
                    RulesList(mode: mode)
                    options
                }
                .panel(padding: 22, color: mode.palette.surface)
                .entrance(1)
            }
            .padding(20)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            Button("Başla", action: start)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .readableWidth()
                .entrance(2)
                .accessibilityIdentifier("basla")
        }
    }
}

struct RulesList: View {
    let mode: GameMode

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(mode.rules, id: \.self) { rule in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: "sparkle").font(.footnote.weight(.black)).foregroundColor(.kehribarAlt).accessibilityHidden(true)
                    Text(rule).font(.body).foregroundColor(.murekkep).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// Yan yana karolardan seçim; seçilen altın olur.
struct ChoiceRow<Value: Hashable>: View {
    let title: String
    let choices: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.karo(.headline)).foregroundColor(.murekkep)
            HStack(spacing: 10) {
                ForEach(choices, id: \.value) { choice in
                    let isOn = choice.value == selection
                    Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { selection = choice.value } } label: {
                        Text(choice.label).font(.karo(.subheadline)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                    }
                    .buttonStyle(DepthButtonStyle(face: isOn ? .kehribar : .zemin, edge: isOn ? .kehribarAlt : .cizgi,
                                                  text: isOn ? .kehribarUstu : .murekkep, corner: 14, minHeight: 46))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }
}

struct DifficultyPicker: View {
    @Binding var level: Difficulty
    var body: some View { ChoiceRow(title: "Zorluk", choices: Difficulty.allCases.map { ($0, $0.title) }, selection: $level) }
}

/// Bir şey hazırlanamadığında gösterilen boş durum.
struct EmptyState: View {
    let text: String

    var body: some View {
        VStack(spacing: 16) {
            MagicBookView(mood: .sad, size: 130)
            Text(text).font(.body.weight(.semibold)).foregroundColor(.white).multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
