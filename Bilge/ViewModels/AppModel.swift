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
    let symbol: String

    init(_ pack: ContentPack) {
        // Bilinmeyen simge adı boş görünmesin.
        symbol = pack.symbol.flatMap { UIImage(systemName: $0) == nil ? nil : $0 } ?? "book.fill"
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
    /// Yüklü olandan yeni uygulama sürümü; yoksa nil.
    @Published private(set) var newRelease: AppRelease?

    let settings: SettingsStore
    let feedback: FeedbackPlaying
    let updates: UpdateService
    let releases: ReleaseService

    private let progressStore: ProgressPersisting
    private let vault: ProgressVault?
    private let contentStore: ContentStore
    private let now: () -> Date
    private let checksReleases: Bool
    private var topics: [String: ContentPack] = [:]
    private var lastReleaseCheck: Date?
    private var toastTask: Task<Void, Never>?

    init(environment: AppEnvironment, now: @escaping () -> Date = Date.init) {
        progressStore = environment.progressStore
        vault = environment.vault
        contentStore = environment.contentStore
        updates = environment.updates
        releases = environment.releases
        checksReleases = environment.checksReleases
        feedback = environment.feedback
        settings = SettingsStore(defaults: environment.defaults, feedback: environment.feedback)
        self.now = now
        // Uygulama silinip yeniden kurulduysa anahtarlıktaki kopyadan sürer.
        progress = environment.progressStore.loadIfPresent() ?? environment.vault?.load() ?? PlayerProgress()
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
            Result { () -> (WordBank, [ContentPack]) in
                let packs = try store.loadPacks()
                return (WordBank(packs: packs), Array(packs.dropFirst()))
            }
        }.value
        switch result {
        case .success(let (bank, packs)):
            installed = packs.map(InstalledPack.init)
            topics = Dictionary(packs.map { ($0.id, $0) }, uniquingKeysWith: { $1 })
            withAnimation(.easeOut(duration: 0.35)) { phase = .ready(bank) }
        case .failure(let error): if bank == nil { phase = .failed(error.localizedDescription) } else { show(error.localizedDescription, .error) }
        }
    }

    /// Tek konuyla oynamak için indirilen paketin içeriği.
    func topic(_ id: String?) -> ContentPack? { id.flatMap { topics[$0] } }

    /// Önce seçili konunun, sonra bütün sözlüğün tanımı.
    func meaning(of word: String, topicID: String?) -> Meaning? {
        topic(topicID)?.meanings.first { $0.word == word } ?? bank?.meaning(of: word)
    }

    // MARK: Sürüm

    /// Açılışta ve uygulamaya dönünce sessizce bakar; en çok üç saatte bir.
    func checkReleaseQuietly() async {
        guard checksReleases, lastReleaseCheck.map({ now().timeIntervalSince($0) > 10_800 }) ?? true else { return }
        lastReleaseCheck = now()
        _ = try? await checkRelease()
    }

    /// Yeni sürüm varsa döndürür ve ana ekranda gösterilmesini sağlar.
    func checkRelease() async throws -> AppRelease? {
        let latest = try await releases.latest()
        newRelease = latest.isNewer(than: AppEnvironment.appVersion) ? latest : nil
        return newRelease
    }

    // MARK: İlerleme

    func refreshDay() { change { ProgressEngine.refresh(&$0, day: today) } }

    func finish(_ result: GameResult) -> RewardSummary {
        var reward = RewardSummary()
        change { reward = ProgressEngine.apply(result, to: &$0, day: today) }
        protect()
        feedback.play(reward.leveledUp ? .levelUp : result.won ? .win : .wrong)
        return reward
    }

    /// Tüy yeterliyse harcar; değilse nedenini söyler.
    func spend(_ cost: Int) -> Bool {
        var paid = false
        change { paid = ProgressEngine.spend(cost, from: &$0) }
        if !paid { showShortage(cost) }
        return paid
    }

    var dailyHidden: HiddenGame? {
        get { progress.dailyHidden.flatMap { $0.day == today ? $0.game : nil } }
        set { change { $0.dailyHidden = newValue.map { .init(day: today, game: $0) } } }
    }

    /// Yarım kalan Harf Çemberi bölümü.
    var wheelGame: WheelGame? {
        get { progress.wheelGame.flatMap { $0.puzzle.level == progress.wheelLevel && !$0.isComplete ? $0 : nil } }
        set { change { $0.wheelGame = newValue } }
    }

    // MARK: Defter

    var dueCards: [NoteCard] { progress.notebook.due(on: today) }

    /// Bilinemeyen soru deftere girer, bilinen kart ilerler.
    func note(_ question: QuizQuestion, isCorrect: Bool) {
        change { ProgressEngine.note(missed: isCorrect ? [] : [question], known: isCorrect ? [question] : [], in: &$0, day: today) }
    }

    func addToNotebook(_ meaning: Meaning) { change { $0.notebook.add(meaning, day: today) } }
    func removeCard(_ id: String) { change { $0.notebook.remove(id) } }

    // MARK: Üç boyutlu dünya

    /// Kayıt dışarıdan değişince (yedek, sıfırlama) artar; dünya baştan yüklenir.
    @Published private(set) var worldVersion = 0

    /// Dünyanın açılışta okuyacağı kayıt. İlk açılışta defterdeki kelimeler ve seviyenin armağanı taşınır.
    var worldSave: String {
        if let saved = progress.world { return saved }
        guard progress.stats.rounds > 0 else { return "{}" }
        let words = Set(progress.notebook.cards.values.map(\.answer))
        let gift: [String: Any] = ["surum": 2, "soz": words.sorted(), "tas": 40 + progress.level.number * 20]
        return (try? JSONSerialization.data(withJSONObject: gift)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    func saveWorld(_ json: String) {
        change { $0.world = json }
        // Son kayıt uygulama arka plana geçerken gelir; anahtarlıktaki kopya geride kalmasın.
        if UIApplication.shared.applicationState != .active { protect() }
    }

    // MARK: Kuşam

    func choose(_ hero: Hero) { change { $0.hero = hero } }

    func wear(_ outfit: Outfit) {
        let isNew = !progress.ownedOutfits.contains(outfit.id)
        var done = false
        change { done = ProgressEngine.wear(outfit, in: &$0) }
        guard done else { showShortage(outfit.price); return }
        feedback.play(isNew ? .levelUp : .tap)
        if isNew { show("\(outfit.title) kuşamı artık senin.", .success) }
    }

    private func showShortage(_ cost: Int) { show("Bunun için \(cost) tüy gerek. Görevleri tamamlayarak tüy kazanabilirsin.", .error) }

    // MARK: Yedek

    /// Anahtarlıktaki kopyayı tazeler; tur bitince ve uygulama arka plana geçince çağrılır.
    func protect() { vault?.save(progress) }

    func backupFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Bilge yedek \(today).json")
        try ProgressBackup.encode(progress).write(to: url, options: .atomic)
        return url
    }

    func restore(from url: URL) {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let saved = try? ProgressBackup.decode(data) else {
            show("Bu dosya bir Bilge yedeği değil.", .error)
            return
        }
        let world = progress.world
        change {
            $0 = saved
            // Dünya'dan önce alınmış yedek, bugünkü dünyayı silmesin.
            if saved.world == nil { $0.world = world }
        }
        worldVersion += 1
        refreshDay()
        protect()
        show("Yedek yüklendi. Seviye \(progress.level.number).", .success)
    }

    func resetProgress() {
        do {
            try progressStore.reset()
            vault?.clear()
            progress = PlayerProgress()
            refreshDay()
            worldVersion += 1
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
