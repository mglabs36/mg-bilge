import SwiftUI

/// Kalınlığı olan, basınca çöken karo. Bütün düğmelerin ve harflerin ortak gövdesi.
struct DepthButtonStyle: ButtonStyle {
    var face: Color = .kehribar
    var edge: Color = .kehribarAlt
    var text: Color = .kehribarUstu
    var corner: CGFloat = 18
    var minHeight: CGFloat = 54
    var alignment: Alignment = .center

    private static let depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        let shape = Layout.shape(corner)
        let isDown = configuration.isPressed
        return configuration.label
            .font(.karo(.headline))
            .foregroundColor(text)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: alignment)
            .background(DepthFace(shape: shape, color: face))
            .offset(y: isDown ? Self.depth - 1 : 0)
            .background(shape.fill(edge).overlay(shape.strokeBorder(Color.cini, lineWidth: Layout.line)).offset(y: Self.depth))
            .padding(.bottom, Self.depth)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: isDown)
    }
}

/// Üstünde ışık şeridi olan, mürekkep çizgili yüz.
private struct DepthFace: View {
    let shape: RoundedRectangle
    let color: Color

    var body: some View {
        shape.fill(color)
            .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.35)).frame(height: 4).padding(.horizontal, 14).padding(.top, 6) }
            .overlay(shape.strokeBorder(Color.cini, lineWidth: Layout.line))
    }
}

/// Ana eylem: altın karo. Kapalıyken rengini yitirir.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        DepthButtonStyle(face: isEnabled ? .kehribar : .cizgi, edge: isEnabled ? .kehribarAlt : .soluk.opacity(0.5),
                         text: isEnabled ? .kehribarUstu : .soluk).makeBody(configuration: configuration)
    }
}

/// İkincil eylem: fildişi karo.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        DepthButtonStyle(face: .yuzey, edge: .cizgi, text: .murekkep).makeBody(configuration: configuration)
    }
}

/// Kendi görünümü olan büyük kartlar için: basınca hafifçe küçülür.
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
