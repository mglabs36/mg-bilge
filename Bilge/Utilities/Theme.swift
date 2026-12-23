import BilgeCore
import SwiftUI

/// Çizgi film dünyası: parşömen, altın ve kalın mürekkep çizgisi.
/// Açık ve koyu karşılıklar Assets.xcassets içindedir.
extension Color {
    static let zemin = Color("Zemin"), yuzey = Color("Yuzey"), cizgi = Color("Cizgi")
    static let murekkep = Color("Murekkep"), soluk = Color("Soluk")
    static let ana = Color("Ana"), anaUstu = Color("AnaUstu"), dogru = Color("Dogru")
    static let kehribar = Color("Kehribar"), kehribarUstu = Color("KehribarUstu"), kehribarAlt = Color("KehribarAlt")
    static let mercan = Color("Mercan")
    /// Karakterlerin ve bütün düğmelerin çevre çizgisi; iki temada da aynıdır.
    static let cini = Color(hex: 0x2B1720)

    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Harf karoları ve başlıklar.
    static func karo(_ style: Font.TextStyle) -> Font { .system(style, design: .rounded).weight(.heavy) }
    /// Sözlük maddesi havası veren tanım yazısı.
    static func sozluk(_ style: Font.TextStyle) -> Font { .system(style, design: .serif) }
}

/// Her oyun modunun kendi sahnesi vardır; beyaz yazı üst renkte de okunur (en az 4,5:1).
struct Palette {
    let top: Color
    let bottom: Color
    let depth: Color
    /// Oyun içi kartlar: açık temada beyaz, koyu temada sahnenin kendi koyu tonu.
    var surface: Color { Self.adaptive(light: UIColor(Color(hex: 0xFFFAEC)), dark: UIColor(depth)) }
    var surfaceEdge: Color { Self.adaptive(light: UIColor(Color(hex: 0xDCC79B)), dark: UIColor(Color(hex: 0x000000).opacity(0.45))) }
    var gradient: LinearGradient { LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom) }

    /// Konu paketlerine kimliğinden hep aynı rengi verir.
    static func forID(_ id: String) -> Palette {
        let sum = id.utf8.reduce(0) { ($0 &* 31 &+ Int($1)) & 0xFFFF }
        return GameMode.allCases[sum % GameMode.allCases.count].palette
    }

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension GameMode {
    var palette: Palette {
        switch self {
        case .wheel: return Palette(top: Color(hex: 0x0B7D6C), bottom: Color(hex: 0x043F41), depth: Color(hex: 0x032E30))
        case .hidden: return Palette(top: Color(hex: 0x2B67C9), bottom: Color(hex: 0x152F6E), depth: Color(hex: 0x0F2350))
        case .quiz: return Palette(top: Color(hex: 0xC4412E), bottom: Color(hex: 0x7A1F2B), depth: Color(hex: 0x5A1420))
        case .chain: return Palette(top: Color(hex: 0xB45C08), bottom: Color(hex: 0x6B2E06), depth: Color(hex: 0x4E2003))
        case .battle: return Palette(top: Color(hex: 0xA3352B), bottom: Color(hex: 0x4A1730), depth: Color(hex: 0x330E22))
        case .search: return Palette(top: Color(hex: 0x4C7A1E), bottom: Color(hex: 0x224513), depth: Color(hex: 0x18330D))
        case .lightning: return Palette(top: Color(hex: 0x3B4FB8), bottom: Color(hex: 0x231A5E), depth: Color(hex: 0x180F45))
        case .match: return Palette(top: Color(hex: 0x7E48BA), bottom: Color(hex: 0x40226F), depth: Color(hex: 0x2E1752))
        }
    }

    var symbol: String {
        switch self {
        case .wheel: return "circle.hexagongrid.fill"
        case .hidden: return "lock.fill"
        case .quiz: return "book.fill"
        case .chain: return "link"
        case .match: return "rectangle.2.swap"
        case .battle: return "shield.fill"
        case .search: return "magnifyingglass"
        case .lightning: return "bolt.fill"
        }
    }
}

enum Layout {
    static let corner: CGFloat = 20
    static let line: CGFloat = 2.5
    static let maxWidth: CGFloat = 560

    static func shape(_ radius: CGFloat = corner) -> RoundedRectangle { RoundedRectangle(cornerRadius: radius, style: .continuous) }

    /// Çember üzerinde, tepeden başlayıp saat yönünde sıralanan yerin merkeze uzaklığı.
    static func circleOffset(slot: Int, count: Int, radius: CGFloat) -> CGSize {
        let angle: Double = Double(slot) / Double(max(1, count)) * 2 * Double.pi - Double.pi / 2
        // Double sürümü açıkça seçilir; eski Xcode'lar CGFloat sürümüyle arasında kararsız kalıyor.
        let x: Double = Foundation.cos(angle), y: Double = Foundation.sin(angle)
        return CGSize(width: CGFloat(x) * radius, height: CGFloat(y) * radius)
    }
}

extension View {
    func panel(padding: CGFloat = 18, color: Color = .yuzey) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Layout.shape().fill(color).overlay(Layout.shape().strokeBorder(Color.cini, lineWidth: Layout.line)))
            .background(Layout.shape().fill(Color.cini).offset(y: 4))
    }

    /// iPad'de satırların aşırı uzamasını önler.
    func readableWidth() -> some View { frame(maxWidth: Layout.maxWidth).frame(maxWidth: .infinity) }
}

extension View {
    /// Çizgi film çevre çizgisi.
    func ink(_ corner: CGFloat) -> some View { overlay(Layout.shape(corner).strokeBorder(Color.cini, lineWidth: Layout.line)) }
}
