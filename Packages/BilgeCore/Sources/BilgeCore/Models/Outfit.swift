/// Tüyle açılan kuşam: kahramanın renkleri.
public struct Outfit: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let price: Int

    public static let all = [
        Outfit(id: "bozkir", title: "Bozkır", price: 0), Outfit(id: "orman", title: "Orman", price: 120),
        Outfit(id: "gece", title: "Gece", price: 180), Outfit(id: "ates", title: "Ateş", price: 260),
        Outfit(id: "buz", title: "Buz", price: 350), Outfit(id: "altin", title: "Kağan", price: 600)
    ]
}

public enum Hero: String, Codable, CaseIterable, Sendable {
    case ata, hatun
    public var title: String { self == .ata ? "Bilge Ata" : "Bilge Hatun" }
}
