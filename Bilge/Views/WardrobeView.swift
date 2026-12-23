import BilgeCore
import SwiftUI

/// Kahraman ve kuşam seçimi. Kuşamlar oyunda kazanılan tüyle alınır.
struct WardrobeView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var swings = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Kuşam").font(.karo(.title2)).foregroundColor(.white).accessibilityAddTraits(.isHeader)
                Spacer()
                FeatherBadge(count: app.progress.feathers)
                Button { dismiss() } label: { Image(systemName: "xmark").font(.body.weight(.heavy)).foregroundColor(.white).frame(width: 44, height: 44) }
                    .accessibilityLabel("Kapat").accessibilityIdentifier("kusam-kapat")
            }
            .padding(.leading, 20).padding(.trailing, 8).padding(.top, 10)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            ScrollView {
                VStack(spacing: 18) {
                    Button { swings += 1; app.feedback.play(.tap) } label: { MascotView(size: 230, swings: swings) }
                        .buttonStyle(CardButtonStyle()).accessibilityLabel(app.progress.hero.title)
                    HeroPicker()
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 2 : 3), spacing: 14) {
                        ForEach(Outfit.all) { outfit in card(outfit) }
                    }
                }
                .padding(20)
                .readableWidth()
            }
        }
        .background(Backdrop(palette: GameMode.match.palette))
        .toasts()
    }

    private func card(_ outfit: Outfit) -> some View {
        let isWorn = app.progress.outfit == outfit.id, isOwned = app.progress.ownedOutfits.contains(outfit.id)
        return Button {
            app.wear(outfit)
            if app.progress.outfit == outfit.id { swings += 1 }
        } label: {
            VStack(spacing: 4) {
                HeroView(hero: app.progress.hero, outfit: outfit.id, size: 72, isStill: true)
                Text(outfit.title).font(.karo(.subheadline))
                if isWorn { Text("Üzerinde").font(.caption.weight(.bold)) } else if isOwned { Text("Giy").font(.caption.weight(.bold)) } else {
                    Label("\(outfit.price)", systemImage: "leaf.fill").font(.caption.weight(.heavy))
                }
            }
        }
        .buttonStyle(DepthButtonStyle(face: isWorn ? .kehribar : .yuzey, edge: isWorn ? .kehribarAlt : .cizgi, text: isWorn ? .kehribarUstu : .murekkep))
        .accessibilityLabel("\(outfit.title), \(isWorn ? "üzerinde" : isOwned ? "senin" : "\(outfit.price) tüy")")
        .accessibilityIdentifier("kusam-\(outfit.id)")
    }
}

/// Bilge Ata ya da Bilge Hatun.
struct HeroPicker: View {
    @EnvironmentObject private var app: AppModel

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Hero.allCases, id: \.self) { hero in
                let isOn = app.progress.hero == hero
                Button { app.choose(hero); app.feedback.play(.tap) } label: { Text(hero.title).lineLimit(1).minimumScaleFactor(0.7) }
                    .buttonStyle(DepthButtonStyle(face: isOn ? .kehribar : .yuzey, edge: isOn ? .kehribarAlt : .cizgi, text: isOn ? .kehribarUstu : .murekkep, corner: 16, minHeight: 48))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("kahraman-\(hero.rawValue)")
            }
        }
    }
}
