import Foundation
import Observation

@MainActor
@Observable
final class MultiStepCoordinator {
    var snippet: Snippet?
    var currentStepIndex: Int = 0
    var lastCopiedAt: Date?

    var currentStep: Step? {
        guard let snippet, currentStepIndex < snippet.steps.count else { return nil }
        return snippet.steps[currentStepIndex]
    }

    var isLast: Bool {
        guard let snippet else { return true }
        return currentStepIndex >= snippet.steps.count - 1
    }

    var totalSteps: Int { snippet?.steps.count ?? 0 }

    func start(_ snippet: Snippet) {
        self.snippet = snippet
        currentStepIndex = 0
        copyCurrent()
    }

    /// Advance to the next step. The new step's content is always copied to
    /// the clipboard, regardless of its `copyBehavior` — so a user who presses
    /// Return repeatedly walks through the snippet hands-free.
    /// Returns `false` when there is no next step (caller should close the
    /// overlay).
    @discardableResult
    func advance() -> Bool {
        guard let snippet else { return false }
        guard currentStepIndex < snippet.steps.count - 1 else { return false }
        currentStepIndex += 1
        copyCurrent()
        return true
    }

    func copyCurrent() {
        guard let step = currentStep else { return }
        ClipboardService.shared.copy(step.content, autoClearAfter: 30)
        lastCopiedAt = Date()
    }

    func reset() {
        snippet = nil
        currentStepIndex = 0
        lastCopiedAt = nil
    }
}
