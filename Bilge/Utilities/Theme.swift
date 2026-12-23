import BilgeCore
import SwiftUI

/// Uygulama simgesindeki dünya: zümrüt gece, altın harf karosu, fildişi tüyler.
/// Açık ve koyu karşılıklar Assets.xcassets içindedir.
extension Color {
    static let zemin = Color("Zemin"), yuzey = Color("Yuzey"), cizgi = Color("Cizgi")
    static let murekkep = Color("Murekkep"), soluk = Color("Soluk")
    static let ana = Color("Ana"), anaUstu = Color("AnaUstu"), dogru = Color("Dogru")
    static let kehribar = Color("Kehribar"), kehribarUstu = Color("KehribarUstu"), kehribarAlt = Color("KehribarAlt")
    static let mercan = Color("Mercan")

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
    var surface: Color { Self.adaptive(light: UIColor(Color(hex: 0xFFFFFF)), dark: UIColor(depth)) }
    var surfaceEdge: Color { Self.adaptive(light: UIColor(Color(hex: 0xD9D3C7)), dark: UIColor(Color(hex: 0x000000).opacity(0.45))) }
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
        }
    }
}

enum Layout {
    static let corner: CGFloat = 20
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
            .background(color, in: Layout.shape())
    }

    /// iPad'de satırların aşırı uzamasını önler.
    func readableWidth() -> some View { frame(maxWidth: Layout.maxWidth).frame(maxWidth: .infinity) }
}
