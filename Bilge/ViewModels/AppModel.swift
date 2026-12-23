import BilgeCore
import SwiftUI

struct Toast: Equatable, Identifiable {
    enum Style { case info, success, error }
    let id = UUID()
    let text: String
    let style: Style
}

struct InstalledPack: Equatable, Identifiable {
    let id: String
    let title: String
    let version: Int
    let items: Int

    init(_ pack: ContentPack) {
        id = pack.id
        title = pack.title
        version = pack.version
        items = pack.meanings.count + pack.idioms.count + pack.synonyms.count + pack.antonyms.count
    }
}

/// Uygulama genelindeki durum: yüklü kelimeler, oyuncu ilerlemesi ve kısa bildirimler.
@MainActor
final class AppModel: ObservableObject {
    enum Phase { case loading, ready(WordBank), failed(String) }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var progress: PlayerProgress
    @Published private(set) var toast: Toast?
    /// Sonradan indirilen paketler.
    @Published private(set) var installed: [InstalledPack] = []

    let settings: SettingsStore
    let feedback: FeedbackPlaying
    let updates: UpdateService

    private let progressStore: ProgressPersisting
    private let contentStore: ContentStore
    private let now: () -> Date
    private var toastTask: Task<Void, Never>?

    init(environment: AppEnvironment, now: @escaping () -> Date = Date.init) {
        progressStore = environment.progressStore
        contentStore = environment.contentStore
        updates = environment.updates
        feedback = environment.feedback
        settings = SettingsStore(defaults: environment.defaults, feedback: environment.feedback)
        self.now = now
        progress = environment.progressStore.load()
        refreshDay()
    }

    var today: DayKey { DayKey(now()) }
    var bank: WordBank? { if case .ready(let bank) = phase { return bank } else { return nil } }
    var streak: Int { progress.currentStreak(on: today) }

    // MARK: İçerik

    /// Kelimeleri arka planda okur. Güncellemeden sonra da çağrılır; o sırada eski kelimeler kullanılmaya devam eder.
    func loadContent() async {
        let store = contentStore
        let result = await Task.detached(priority: .userInitiated) { 
            Result { () -> (WordBank, [InstalledPack]) in
                let packs = try store.loadPacks()
                return (WordBank(packs: packs), packs.dropFirst().map(InstalledPack.init))
            }
        }.value
        switch result {
        case .success(let (bank, packs)):
            installed = packs
            withAnimation(.easeOut(duration: 0.35)) { phase = .ready(bank) }
        case .failure(let error): if bank == nil { phase = .failed(error.localizedDescription) } else { show(error.localizedDescription, .error) }
        }
    }

    // MARK: İlerleme

    func refreshDay() { change { ProgressEngine.refresh(&$0, day: today) } }

    func finish(_ result: GameResult) -> RewardSummary {
        var reward = RewardSummary()
        change { reward = ProgressEngine.apply(result, to: &$0, day: today) }
        feedback.play(reward.leveledUp ? .levelUp : result.won ? .win : .wrong)
        return reward
    }

    /// Tüy yeterliyse harcar; değilse nedenini söyler.
    func spend(_ cost: Int) -> Bool {
        var paid = false
        change { paid = ProgressEngine.spend(cost, from: &$0) }
        if !paid { show("Bu ipucu \(cost) tüy. Görevleri tamamlayarak tüy kazanabilirsin.", .error) }
        return paid
    }

    var dailyHidden: HiddenGame? {
        get { progress.dailyHidden.flatMap { $0.day == today ? $0.game : nil } }
        set { change { $0.dailyHidden = newValue.map { .init(day: today, game: $0) } } }
    }

    func resetProgress() {
        do {
            try progressStore.reset()
            progress = PlayerProgress()
            refreshDay()
            show("İlerleme sıfırlandı.", .success)
        } catch { show("İlerleme silinemedi. Yeniden dene.", .error) }
    }

    private func change(_ edit: (inout PlayerProgress) -> Void) {
        var copy = progress
        edit(&copy)
        guard copy != progress else { return }
        progress = copy
        do { try progressStore.save(copy) } catch { show("İlerlemen kaydedilemedi. Telefonda boş yer kalmamış olabilir.", .error) }
    }

    // MARK: Bildirim

    func show(_ text: String, _ style: Toast.Style = .info) {
        toastTask?.cancel()
        toast = Toast(text: text, style: style)
        UIAccessibility.post(notification: .announcement, argument: text)
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled { self?.toast = nil }
        }
    }
}
