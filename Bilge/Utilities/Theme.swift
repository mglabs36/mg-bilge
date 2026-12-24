import BilgeCore
import SwiftUI

/// Alacakaranlık: mor taş, kemik rengi ve altın ışık. Üç boyutlu dünyanın renkleri.
/// Açık ve koyu karşılıklar Assets.xcassets içindedir.
extension Color {
    static let zemin = Color("Zemin"), yuzey = Color("Yuzey"), cizgi = Color("Cizgi")
    static let murekkep = Color("Murekkep"), soluk = Color("Soluk")
    static let ana = Color("Ana"), anaUstu = Color("AnaUstu"), dogru = Color("Dogru")
    static let kehribar = Color("Kehribar"), kehribarUstu = Color("KehribarUstu"), kehribarAlt = Color("KehribarAlt")
    static let mercan = Color("Mercan")
    /// Kartların dışında, doğrudan zemine yazılan yazı.
    static let zeminUstu = Color("ZeminUstu"), zeminSoluk = Color("ZeminSoluk")
    /// Siluetlerin siyahı ve arkalarındaki kemik rengi; iki temada da aynıdır.
    static let cini = Color(hex: 0x0B0A0A), kemik = Color(hex: 0xD9D2C3)

    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Harf karoları ve başlıklar: Anton, dar ve sert. Kullanıcının yazı boyutuyla büyür.
    static func karo(_ style: Font.TextStyle) -> Font {
        let size: CGFloat
        switch style {
        case .largeTitle: size = 38
        case .title: size = 31
        case .title2: size = 25
        case .title3: size = 21
        case .subheadline: size = 16
        case .footnote, .caption: size = 14
        default: size = 18
        }
        return .custom("Anton-Regular", size: size, relativeTo: style)
    }
    /// Boyutu karonun kendisine bağlı harfler.
    static func karo(size: CGFloat) -> Font { .custom("Anton-Regular", fixedSize: size) }
    /// Sözlük maddesi havası veren tanım yazısı.
    static func sozluk(_ style: Font.TextStyle) -> Font { .system(style, design: .serif) }
}

/// Kartların ve simge karelerinin rengi: mor taş ya da bakır. Beyaz yazı ikisinde de okunur (en az 4,5:1).
struct Palette {
    let top: Color
    let bottom: Color
    var surface: Color { .yuzey }
    var surfaceEdge: Color { Color(hex: 0x8E8678) }
    var gradient: LinearGradient { LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom) }

    static let coal = Palette(top: Color(hex: 0x4A4260), bottom: Color(hex: 0x2A2440))
    static let blood = Palette(top: Color(hex: 0xB0620A), bottom: Color(hex: 0x7A3E06))

    /// Konu paketlerine kimliğinden hep aynı rengi verir.
    static func forID(_ id: String) -> Palette {
        let sum = id.utf8.reduce(0) { ($0 &* 31 &+ Int($1)) & 0xFFFF }
        return GameMode.allCases[sum % GameMode.allCases.count].palette
    }
}

extension GameMode {
    var palette: Palette {
        switch self {
        case .battle, .quiz, .chain, .match: return .blood
        case .wheel, .hidden, .search, .lightning: return .coal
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

/// Sol üst ve sağ alt köşesi kılıçla kesilmiş gibi duran dörtgen.
struct CutShape: InsettableShape {
    var cut: CGFloat
    private var inset: CGFloat = 0

    init(cut: CGFloat) { self.cut = cut }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let c = max(0, min(cut, min(r.width, r.height) * 0.34) - inset * 0.4)
        return Path { p in
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> CutShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

enum Layout {
    static let corner: CGFloat = 20
    static let line: CGFloat = 2
    static let maxWidth: CGFloat = 560

    static func shape(_ radius: CGFloat = corner) -> CutShape { CutShape(cut: radius * 0.6) }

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
            .environment(\.colorScheme, .light) // kart iki temada da açık renklidir; sistem denetimleri de ona uysun
            .background(Layout.shape().fill(color).overlay(Layout.shape().strokeBorder(Color.cini, lineWidth: Layout.line)))
            .background(Layout.shape().fill(Color.cini).offset(y: 4))
    }

    /// iPad'de satırların aşırı uzamasını önler.
    func readableWidth() -> some View { frame(maxWidth: Layout.maxWidth).frame(maxWidth: .infinity) }
}

extension View {
    /// Siyah çevre çizgisi.
    func ink(_ corner: CGFloat) -> some View { overlay(Layout.shape(corner).strokeBorder(Color.cini, lineWidth: Layout.line)) }
}
