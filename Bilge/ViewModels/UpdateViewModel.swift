import BilgeCore
import SwiftUI

@MainActor
final class UpdateViewModel: ObservableObject {
    enum State: Equatable {
        case idle, checking, upToDate, available([PackInfo]), downloading(Double), installed([String]), failed(String)
    }

    @Published private(set) var state: State = .idle

    private let app: AppModel
    private var task: Task<Void, Never>?

    init(app: AppModel) { self.app = app }

    var isBusy: Bool {
        switch state {
        case .checking, .downloading: return true
        default: return false
        }
    }

    func check() {
        guard !isBusy else { return }
        state = .checking
        run { [app] in
            let packs = try await app.updates.availableUpdates()
            return packs.isEmpty ? .upToDate : .available(packs)
        }
    }

    func install(_ packs: [PackInfo]) {
        guard !isBusy else { return }
        state = .downloading(0)
        run { [app, weak self] in
            try await app.updates.install(packs) { fraction in
                Task { @MainActor in self?.report(fraction) }
            }
            await app.loadContent()
            app.feedback.play(.win)
            return .installed(packs.map(\.title))
        }
    }

    func cancel() {
        task?.cancel()
        state = .idle
    }

    private func report(_ fraction: Double) {
        if case .downloading(let old) = state, fraction > old { state = .downloading(fraction) }
    }

    private func run(_ work: @escaping @MainActor () async throws -> State) {
        task?.cancel()
        task = Task { [weak self] in
            do {
                let next = try await work()
                if !Task.isCancelled { self?.state = next }
            } catch is CancellationError {
                self?.state = .idle
            } catch {
                if !Task.isCancelled { self?.state = .failed(error.localizedDescription) }
            }
        }
    }
}
