import BilgeCore
import SwiftUI

/// Sekmelerin ortak düzeni: büyük başlık ve kayan içerik.
struct TabPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title).font(.karo(.largeTitle)).foregroundColor(.zeminUstu).accessibilityAddTraits(.isHeader)
                content
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .readableWidth()
        }
        .background(Color.zemin.ignoresSafeArea())
    }
}

struct QuestsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private var quests: [Quest] { app.progress.quests?.quests ?? [] }

    var body: some View {
        TabPage(title: "Görevler") {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bugün").font(.karo(.title2))
                        Text("Her gece yarısı yenilenir").font(.subheadline.weight(.semibold)).opacity(0.9)
                    }
                    Spacer()
                    MascotView(mood: !quests.isEmpty && quests.allSatisfy(\.isDone) ? .happy : .calm, size: 84)
                }
                .foregroundColor(.white)
                ForEach(quests) { questRow($0) }
            }
            .padding(18)
            .background(GameMode.wheel.palette.gradient, in: Layout.shape(28)).ink(28)
            .entrance(0)

            Text("Başarımlar").font(.karo(.title2)).foregroundColor(.zeminUstu).padding(.top, 8)
            Text("\(app.progress.achievements.count) / \(Achievement.all.count) kazanıldı").font(.subheadline.weight(.semibold)).foregroundColor(.zeminSoluk).padding(.top, -12)
            let columns = Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Array(Achievement.all.enumerated()), id: \.element.id) { i, a in medal(a).entrance(min(i, 6)) }
            }
        }
    }

    private func questRow(_ quest: Quest) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Layout.shape(20).fill(quest.isDone ? Color.kehribar : .white.opacity(0.12)).frame(width: 40, height: 40)
                Image(systemName: quest.isDone ? "checkmark" : "star.fill").font(.headline.weight(.black)).foregroundColor(quest.isDone ? .kehribarUstu : .white)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(quest.title).font(.subheadline.weight(.bold)).foregroundColor(.white)
                Bar(fraction: Double(quest.progress) / Double(quest.target), tint: .kehribar, track: .white.opacity(0.12))
            }
            VStack(spacing: 0) {
                Text("\(quest.progress)/\(quest.target)").font(.karo(.subheadline)).monospacedDigit()
                Label("\(quest.reward)", systemImage: "leaf.fill").font(.caption.weight(.bold)).foregroundColor(.white.opacity(0.85))
                    .accessibilityLabel("Ödül \(quest.reward) tüy")
            }
            .foregroundColor(.white)
        }
        .accessibilityElement(children: .combine)
    }

    private func medal(_ a: Achievement) -> some View {
        let isWon = app.progress.achievements[a.id] != nil
        let value = a.progress(in: app.progress)
        return VStack(spacing: 8) {
            ZStack {
                Layout.shape(20).fill(isWon ? Color.kehribarAlt : Color.cizgi).offset(y: 4)
                Layout.shape(20).fill(isWon ? Color.kehribar : Color(hex: 0xE9E3D6))
                Image(systemName: a.symbol).font(.title2.weight(.heavy)).foregroundColor(isWon ? .kehribarUstu : .soluk)
            }
            .frame(width: 62, height: 62)
            Text(a.title).font(.karo(.subheadline)).foregroundColor(.murekkep).multilineTextAlignment(.center)
            Text(a.detail).font(.caption).foregroundColor(.soluk).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if isWon { Text("Kazandın").font(.caption.weight(.heavy)).foregroundColor(.dogru) } else {
                Bar(fraction: Double(value) / Double(a.target), height: 8)
                Text("\(value) / \(a.target)").font(.caption.weight(.semibold)).monospacedDigit().foregroundColor(.soluk)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 178)
        .padding(14)
        .background(Color.yuzey, in: Layout.shape(22)).ink(22)
        .accessibilityElement(children: .combine)
    }
}
