import Foundation

/// Süreli turların geri sayımı. Uygulama arka plana geçince durdurulur.
@MainActor
final class RoundTimer: ObservableObject {
    @Published private(set) var remaining: Double = 0
    private(set) var total: Double = 1
    var isPaused = false

    private var task: Task<Void, Never>?

    var fraction: Double { max(0, min(1, remaining / total)) }
    var isRunning: Bool { task != nil }

    func start(_ seconds: Double, onExpire: @escaping @MainActor () -> Void) {
        stop()
        total = max(0.1, seconds)
        remaining = total
        task = Task { [weak self] in
            var last = Date()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard let self, !Task.isCancelled else { return }
                let now = Date()
                if !self.isPaused { self.remaining = max(0, self.remaining - now.timeIntervalSince(last)) }
                last = now
                if self.remaining <= 0 {
                    self.task = nil
                    onExpire()
                    return
                }
            }
        }
    }

    /// Yanlış yanıtın götürdüğü süre.
    func subtract(_ seconds: Double) { remaining = max(0, remaining - seconds) }

    func stop() {
        task?.cancel()
        task = nil
    }

    deinit { task?.cancel() }
}
