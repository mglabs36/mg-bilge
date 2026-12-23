import BilgeCore
import SwiftUI

/// Kaydırarak ya da dokunarak harf seçilen çember. Oyunda ve eğitimde aynı bileşen kullanılır.
struct LetterWheel: View {
    let letters: [Character]
    /// Harflerin çemberdeki yerleşim sırası.
    let order: [Int]
    let selection: [Int]
    let extend: (Int) -> Void
    let tap: (Int) -> Void
    let clear: () -> Void
    let submit: () -> Void
    var shuffle: (() -> Void)?
    /// Eğitimde yol gösteren elin izleyeceği harfler.
    var guide: [Int] = []

    @State private var finger: CGPoint?
    @State private var isDragging = false
    private static let space = "cember"

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let tile = side * (letters.count > 6 ? 0.215 : 0.235)
            let radius = side / 2 - tile / 2 - 8
            ZStack {
                Circle().fill(.white.opacity(0.14)).overlay(Circle().strokeBorder(.white.opacity(0.22), lineWidth: 2))
                    .frame(width: side, height: side).position(center)
                path(center: center, radius: radius)
                    .stroke(Color.kehribar, style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
                ForEach(Array(order.enumerated()), id: \.element) { slot, index in
                    letter(index, size: tile).position(point(slot, center: center, radius: radius))
                }
                if let shuffle {
                    Button(action: shuffle) {
                        Image(systemName: "shuffle").font(.title3.weight(.bold)).foregroundColor(.white).frame(width: 56, height: 56)
                    }
                    .position(center)
                    .accessibilityLabel("Harfleri karıştır")
                }
                if !guide.isEmpty, selection.isEmpty { guideHand(center: center, radius: radius) }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: order)
            .contentShape(Rectangle())
            .coordinateSpace(name: Self.space)
            .gesture(drag(center: center, radius: radius, tile: tile))
        }
    }

    private func letter(_ index: Int, size: CGFloat) -> some View {
        let isSelected = selection.contains(index)
        return Text(Turkish.upper(letters[index]))
            .font(.system(size: size * 0.54, weight: .black, design: .rounded))
            .foregroundColor(isSelected ? .kehribarUstu : Color(hex: 0x0B3130))
            .frame(width: size, height: size)
            .background(isSelected ? Color.kehribar : Color(hex: 0xFFFBF0), in: Circle())
            .background(Circle().fill(isSelected ? Color.kehribarAlt : Color(hex: 0xD9C7A0)).offset(y: 5))
            .scaleEffect(isSelected ? 1.14 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: isSelected)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Turkish.upper(letters[index]))
            .accessibilityIdentifier("harf-\(index)")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { tap(index) }
    }

    /// Harfler arasında gidip gelen el; oyuncu dokununca kaybolur.
    private func guideHand(center: CGPoint, radius: CGFloat) -> some View {
        let stops = guide.compactMap { order.firstIndex(of: $0) }.map { point($0, center: center, radius: radius) }
        return TimelineView(.animation(minimumInterval: FrameRate.interval(40))) { timeline in
            let cycle = Double(stops.count) + 0.6
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
            let leg = min(Int(t), max(0, stops.count - 2))
            let part = CGFloat(min(1, max(0, (t - Double(leg)) * 1.4)))
            let a = stops[leg], b = stops[min(leg + 1, stops.count - 1)]
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 40))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.4), radius: 5, y: 3)
                .position(x: a.x + (b.x - a.x) * part + 18, y: a.y + (b.y - a.y) * part + 26)
                .opacity(t > Double(stops.count) ? 0 : 1)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func point(_ slot: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let offset = Layout.circleOffset(slot: slot, count: order.count, radius: radius)
        return CGPoint(x: center.x + offset.width, y: center.y + offset.height)
    }

    private func path(center: CGPoint, radius: CGFloat) -> Path {
        Path { path in
            let points = selection.compactMap { index in order.firstIndex(of: index) }.map { point($0, center: center, radius: radius) }
            guard let first = points.first else { return }
            path.move(to: first)
            points.dropFirst().forEach { path.addLine(to: $0) }
            if isDragging, let finger { path.addLine(to: finger) }
        }
    }

    private func drag(center: CGPoint, radius: CGFloat, tile: CGFloat) -> some Gesture {
        func hit(_ p: CGPoint) -> Int? {
            order.enumerated().first { slot, _ in
                let c = point(slot, center: center, radius: radius)
                return hypot(c.x - p.x, c.y - p.y) < tile * 0.55
            }?.element
        }
        return DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .onChanged { value in
                let moved = hypot(value.translation.width, value.translation.height) > tile * 0.4
                if moved, !isDragging, let start = hit(value.startLocation) {
                    // Kaydırma başladı: dokunarak seçilenler bırakılır, yeni kelime başlar.
                    clear()
                    extend(start)
                    isDragging = true
                }
                guard isDragging else { return }
                finger = value.location
                if let index = hit(value.location), selection.last != index { extend(index) }
            }
            .onEnded { value in
                if isDragging { submit() } else if let index = hit(value.startLocation) { tap(index) }
                isDragging = false
                finger = nil
            }
    }
}
