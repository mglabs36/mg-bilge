import BilgeCore
import SwiftUI

/// Oynayarak öğreten kısa eğitim. İlk açılışta gösterilir, Ayarlar'dan yeniden açılabilir.
struct TutorialView: View {
    private enum Step: Int, CaseIterable { case welcome, wheel, marks, hint, modes }

    let finish: () -> Void
    @EnvironmentObject private var app: AppModel
    @State private var step = Step.welcome
    /// Adımın alıştırması yapıldı mı; yapılmadan ilerleme düğmesi açılmaz.
    @State private var isSolved = false
    @State private var selection: [Int] = []
    @State private var shakes = 0
    @State private var wrongAnswer = false

    private static let word: [Character] = ["s", "ö", "z"]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(Step.allCases, id: \.self) { s in
                    Capsule().fill(s.rawValue <= step.rawValue ? Color.kehribar : .white.opacity(0.25)).frame(height: 7)
                }
                Button("Geç", action: finish).font(.karo(.subheadline)).foregroundColor(.white).frame(minWidth: 56, minHeight: 44)
                    .accessibilityIdentifier("egitim-gec")
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, 20)
            ScrollView {
                page.padding(20).frame(maxWidth: .infinity).readableWidth()
                    .id(step)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
            }
            Button(step == .modes ? "Oynamaya başla" : "Devam", action: next)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canContinue)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .readableWidth()
                .accessibilityIdentifier("egitim-devam")
        }
        .background(Backdrop(palette: palette))
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: step)
        .animation(.spring(response: 0.4, dampingFraction: 0.65), value: isSolved)
    }

    private var palette: Palette { step == .marks ? GameMode.hidden.palette : step == .modes ? GameMode.match.palette : GameMode.wheel.palette }
    private var canContinue: Bool { isSolved || step == .welcome || step == .modes }

    private func next() {
        app.feedback.play(.tap)
        guard let following = Step(rawValue: step.rawValue + 1) else { app.feedback.play(.win); finish(); return }
        isSolved = false
        selection = []
        step = following
    }

    private func solve() {
        guard !isSolved else { return }
        isSolved = true
        app.feedback.play(.correct)
    }

    @ViewBuilder private var page: some View {
        switch step {
        case .welcome: welcome
        case .wheel: wheel
        case .marks: marks
        case .hint: hint
        case .modes: modes
        }
    }

    private func title(_ text: String, _ detail: String) -> some View {
        VStack(spacing: 10) {
            Text(text).font(.system(.largeTitle, design: .rounded).weight(.black)).accessibilityAddTraits(.isHeader)
            Text(detail).font(.title3.weight(.medium)).opacity(0.95)
        }
        .foregroundColor(.white)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Adımlar

    private var welcome: some View {
        VStack(spacing: 20) {
            MascotView(mood: .happy, size: 240).padding(.top, 10)
            title("Bilge'ye hoş geldin", "Harf Hırsızı kelimeleri çaldı. Onları geri almak için bir yoldaş seç.")
            HeroPicker()
        }
    }

    private var wheel: some View {
        VStack(spacing: 20) {
            title(isSolved ? "İşte bu!" : "Harfleri birleştir",
                  isSolved ? "Parmağını kaldırınca kelime kendiliğinden gönderilir." : "Parmağını S, Ö ve Z üzerinde kaydırıp SÖZ yaz.")
            HStack(spacing: 8) {
                ForEach(Array(Self.word.enumerated()), id: \.offset) { i, letter in
                    LetterTile(text: isSolved || selection.count > i ? Turkish.upper(isSolved ? letter : Self.word[selection[i]]) : " ", size: 58,
                               face: isSolved ? .kehribar : .white.opacity(0.16), edge: isSolved ? .kehribarAlt : .clear, ink: isSolved ? .kehribarUstu : .white)
                }
            }
            .shake(on: shakes)
            LetterWheel(letters: Self.word, order: [0, 1, 2], selection: selection, extend: extend, tap: tapLetter, clear: { selection = [] },
                        submit: submit, guide: isSolved ? [] : [0, 1, 2])
                .frame(height: 290)
                .allowsHitTesting(!isSolved)
        }
        .padding(.top, 12)
    }

    private func extend(_ index: Int) {
        guard !selection.contains(index) else { return }
        selection.append(index)
        app.feedback.play(.tap)
    }

    /// Kaydırmak yerine tek tek dokunarak da tamamlanır.
    private func tapLetter(_ index: Int) {
        extend(index)
        if selection.count == Self.word.count { submit() }
    }

    private func submit() {
        if selection == [0, 1, 2] { solve() } else {
            shakes += 1
            app.feedback.play(.wrong)
            selection = []
        }
    }

    private var marks: some View {
        VStack(spacing: 20) {
            title("Renkleri oku", "Gizli Kelime'de her tahminden sonra karolar ipucu verir.")
            HStack(spacing: 7) {
                ForEach(Array("KALEM".enumerated()), id: \.offset) { i, letter in
                    MarkTile(text: String(letter), mark: HiddenGame.marks(for: "kalem", answer: "kitap")[i], size: 56, flipDelay: 0.5 + Double(i) * 0.25)
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                legend("K", .correct, "Doğru harf, doğru yer")
                legend("A", .present, "Harf var, yeri başka")
                legend("L", .absent, "Bu harf kelimede yok")
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.black.opacity(0.22), in: Layout.shape())
            Text(isSolved ? "Aynen öyle. Gizli kelime KİTAP'tı." : wrongAnswer ? "Tam değil. Sarı karonun anlamına bir daha bak." : "Peki A harfi kelimenin neresinde?")
                .font(.karo(.headline)).foregroundColor(.white).multilineTextAlignment(.center)
            if !isSolved {
                VStack(spacing: 10) {
                    choice("İkinci sırada", id: "yanlis") { wrongAnswer = true; app.feedback.play(.wrong) }
                    choice("Başka bir sırada", id: "dogru") { solve() }
                }
            }
        }
        .padding(.top, 12)
    }

    private func legend(_ text: String, _ mark: LetterMark, _ meaning: String) -> some View {
        HStack(spacing: 14) {
            MarkTile(text: text, mark: mark, size: 38)
            Text(meaning).font(.body.weight(.semibold)).foregroundColor(.white)
        }
        .accessibilityElement(children: .combine)
    }

    private func choice(_ text: String, id: String, action: @escaping () -> Void) -> some View {
        Button(text, action: action).buttonStyle(DepthButtonStyle(face: Color(hex: 0xFFFBF0), edge: Color(hex: 0xC9D6F2), text: Color(hex: 0x14224F)))
            .accessibilityIdentifier("egitim-\(id)")
    }

    private var hint: some View {
        VStack(spacing: 22) {
            title("Takılırsan ipucu al", "Oynadıkça tüy kazanırsın. Tüylerle ipucu alınır. Şimdi ampule dokun, bu seferki bizden.")
            HStack(spacing: 8) {
                ForEach(Array("BİLGİ".enumerated()), id: \.offset) { i, letter in
                    let isOpen = i < 3 || isSolved
                    LetterTile(text: isOpen ? String(letter) : " ", size: 52, face: isOpen ? .kehribar : .white.opacity(0.16),
                               edge: isOpen ? .kehribarAlt : .clear)
                        .rotation3DEffect(.degrees(i >= 3 && isSolved ? 360 : 0), axis: (x: 1, y: 0, z: 0))
                }
            }
            Button(action: solve) {
                Label(isSolved ? "Harfler açıldı" : "İpucu", systemImage: "lightbulb.fill").font(.karo(.title3))
            }
            .buttonStyle(DepthButtonStyle(face: Color(hex: 0xFFFBF0), edge: Color(hex: 0xD9C7A0), text: Color(hex: 0x0B3130)))
            .frame(maxWidth: 240)
            .accessibilityIdentifier("egitim-ipucu")
            VStack(alignment: .leading, spacing: 14) {
                fact("leaf.fill", "Tur kazan, bonus kelime bul: tüy gelir")
                fact("checklist", "Her gün üç görev seni bekler")
                fact("flame.fill", "Her gün oynarsan serin uzar")
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.black.opacity(0.22), in: Layout.shape())
        }
        .padding(.top, 12)
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title3.weight(.bold)).foregroundColor(.kehribar).frame(width: 30)
            Text(text).font(.body.weight(.semibold)).foregroundColor(.white)
        }
        .accessibilityElement(children: .combine)
    }

    private var modes: some View {
        VStack(spacing: 16) {
            title("Sekiz oyun seni bekliyor", "Ayarlar'daki kelime paketleriyle yeni konular ekleyebilirsin.")
            ForEach(Array(GameMode.allCases.enumerated()), id: \.element) { i, mode in
                HStack(spacing: 14) {
                    Image(systemName: mode.symbol).font(.title3.weight(.heavy)).foregroundColor(.white)
                        .frame(width: 48, height: 48).background(mode.palette.gradient, in: Layout.shape(14)).ink(14)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mode.title).font(.karo(.headline)).foregroundColor(.white)
                        Text(mode.summary).font(.subheadline).foregroundColor(.white.opacity(0.92)).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(.black.opacity(0.22), in: Layout.shape())
                .accessibilityElement(children: .combine)
                .entrance(i)
            }
        }
        .padding(.top, 12)
    }
}
