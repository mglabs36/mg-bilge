import BilgeCore
import SwiftUI

@MainActor
final class UpdateViewModel: ObservableObject {
    enum Phase: Equatable { case idle, checking, ready, failed(String) }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var available: [PackInfo] = []
    /// İndirme sürerken 0–1 arası; yoksa nil.
    @Published private(set) var progress: Double?

    private let app: AppModel
    private var task: Task<Void, Never>?

    init(app: AppModel) { self.app = app }

    var isBusy: Bool { phase == .checking || progress != nil }

    func check() {
        guard !isBusy else { return }
        phase = .checking
        run { [app, weak self] in
            let packs = try await app.updates.availableUpdates()
            self?.available = packs
        }
    }

    func install(_ packs: [PackInfo]) {
        guard !isBusy, !packs.isEmpty else { return }
        progress = 0
        run { [app, weak self] in
            // Yarıda kalırsa o ana kadar inenler yüklü sayılır ve listeden düşer.
            let result: Result<Void, Error>
            do {
                try await app.updates.install(packs) { fraction in Task { @MainActor in self?.report(fraction) } }
                result = .success(())
            } catch { result = .failure(error) }
            await app.loadContent()
            self?.dropInstalled()
            try result.get()
            app.feedback.play(.win)
            app.show(packs.count == 1 ? "\(packs[0].title) yüklendi. Yeni kelimeler oyunda." : "\(packs.count) paket yüklendi. Yeni kelimeler oyunda.", .success)
        }
    }

    func cancel() { task?.cancel() }

    private func dropInstalled() {
        let versions = Dictionary(app.installed.map { ($0.id, $0.version) }, uniquingKeysWith: max)
        available.removeAll { (versions[$0.id] ?? 0) >= $0.version }
    }

    private func report(_ fraction: Double) {
        if let old = progress, fraction > old { progress = fraction }
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        task = Task { [weak self] in
            var next = Phase.ready
            do { try await work() } catch is CancellationError {
                next = self?.phase == .checking ? .idle : .ready
            } catch { next = .failed(error.localizedDescription) }
            self?.progress = nil
            self?.phase = next
        }
    }
}
