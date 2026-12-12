import Foundation
import Observation

@MainActor
@Observable
final class StreamTaskController {
    private(set) var isRunning = false
    var errorMessage: String?

    private var activeTask: Task<Void, Never>?
    private var activeToken = UUID()

    func run(
        debounce: Duration = .zero,
        operation: @escaping @MainActor () async throws -> Void
    ) {
        activeTask?.cancel()

        let token = UUID()
        activeToken = token
        isRunning = true
        errorMessage = nil

        activeTask = Task { @MainActor in
            defer {
                if activeToken == token {
                    isRunning = false
                    activeTask = nil
                }
            }

            do {
                if debounce > .zero {
                    try await Task.sleep(for: debounce)
                }
                try Task.checkCancellation()
                try await operation()
            } catch is CancellationError {
                return
            } catch {
                guard activeToken == token else { return }
                errorMessage = error.localizedDescription
            }
        }
    }

    func cancel() {
        activeTask?.cancel()
        activeTask = nil
        activeToken = UUID()
        isRunning = false
    }
}
