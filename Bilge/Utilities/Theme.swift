import SwiftUI

/// İznik çinisinden alınan renkler. Açık ve koyu karşılıkları Assets.xcassets içindedir.
extension Color {
    static let zemin = Color("Zemin"), yuzey = Color("Yuzey"), cizgi = Color("Cizgi")
    static let murekkep = Color("Murekkep"), soluk = Color("Soluk")
    static let kobalt = Color("Kobalt"), kobaltUstu = Color("KobaltUstu")
    static let turkuaz = Color("Turkuaz"), turkuazUstu = Color("TurkuazUstu")
    static let kehribar = Color("Kehribar"), kehribarUstu = Color("KehribarUstu")
    static let mercan = Color("Mercan"), pasif = Color("Pasif")
}

extension Font {
    /// Harf karoları ve başlıklar.
    static func karo(_ style: Font.TextStyle) -> Font { .system(style, design: .rounded).weight(.bold) }
    /// Sözlük maddesi havası veren tanım yazısı.
    static func sozluk(_ style: Font.TextStyle) -> Font { .system(style, design: .serif) }
}

enum Layout {
    static let corner: CGFloat = 16
    static let maxWidth: CGFloat = 560

    /// Çember üzerinde, tepeden başlayıp saat yönünde sıralanan yerin merkeze uzaklığı.
    static func circleOffset(slot: Int, count: Int, radius: CGFloat) -> CGSize {
        let angle: Double = Double(slot) / Double(max(1, count)) * 2 * Double.pi - Double.pi / 2
        // Double sürümü açıkça seçilir; eski Xcode'lar CGFloat sürümüyle arasında kararsız kalıyor.
        let x: Double = Foundation.cos(angle), y: Double = Foundation.sin(angle)
        return CGSize(width: CGFloat(x) * radius, height: CGFloat(y) * radius)
    }
}

/// Ana eylem düğmesi.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.karo(.headline))
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .foregroundColor(isEnabled ? .kobaltUstu : .soluk)
            .background(isEnabled ? Color.kobalt : Color.cizgi, in: RoundedRectangle(cornerRadius: Layout.corner, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// İkincil eylem düğmesi.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.karo(.headline))
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .foregroundColor(.kobalt)
            .background(Color.yuzey, in: RoundedRectangle(cornerRadius: Layout.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Layout.corner, style: .continuous).strokeBorder(Color.cizgi, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Oyun karoları için: devre dışıyken soluklaşmaz, çünkü rengi zaten sonucu (doğru, eşleşti) anlatır.
struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Shake: GeometryEffect {
    var animatableData: CGFloat
    init(count: Int) { animatableData = CGFloat(count) }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(animatableData * .pi * 4), y: 0))
    }
}

private struct ShakeModifier: ViewModifier {
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.modifier(Shake(count: reduceMotion ? 0 : count)).animation(.linear(duration: 0.35), value: count)
    }
}

extension View {
    /// Yanlış denemede içeriği kısa süre sallar; "Hareketi Azalt" açıksa sallamaz.
    func shake(on count: Int) -> some View { modifier(ShakeModifier(count: count)) }

    func panel(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.yuzey, in: RoundedRectangle(cornerRadius: Layout.corner, style: .continuous))
    }

    /// iPad'de satırların aşırı uzamasını önler.
    func readableWidth() -> some View { frame(maxWidth: Layout.maxWidth).frame(maxWidth: .infinity) }
}
