import AppKit

@MainActor
final class ClipboardService {
    static let shared = ClipboardService()

    private var clearTask: Task<Void, Never>?

    private init() {}

    func copy(_ text: String, autoClearAfter seconds: TimeInterval? = 30) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        clearTask?.cancel()
        guard let seconds, seconds > 0 else { return }
        let snapshot = text
        clearTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            if NSPasteboard.general.string(forType: .string) == snapshot {
                NSPasteboard.general.clearContents()
            }
            self?.clearTask = nil
        }
    }
}
