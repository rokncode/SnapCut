import SwiftUI

struct MultiStepOverlay: View {
    @Bindable var coordinator: MultiStepCoordinator
    var hotkeyDisplay: String
    var onNext: () -> Void
    var onClose: () -> Void

    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let snippet = coordinator.snippet {
                HStack {
                    Text(snippet.name)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                    Spacer()
                    StepIndicator(count: snippet.steps.count, current: coordinator.currentStepIndex)
                }

                if let step = coordinator.currentStep {
                    stepBlock(step)
                    actionRow
                }
            }
        }
        .padding(16)
        .frame(width: 320)
        .snapCutGlass(cornerRadius: 14)
    }

    private func stepBlock(_ step: Step) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(step.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    coordinator.copyCurrent()
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
                .help(Text("Copy"))
            }
            Text(displayContent(step))
                .font(.system(.body, design: .monospaced))
                .lineLimit(3)
                .foregroundStyle(.primary)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
            if coordinator.lastCopiedAt != nil {
                Label("Copied to clipboard", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: coordinator.currentStepIndex)
    }

    private var actionRow: some View {
        VStack(spacing: 6) {
            Button {
                onNext()
            } label: {
                HStack(spacing: 6) {
                    Text(coordinator.isLast ? "Done" : "Next step")
                    Image(systemName: arrowSymbol)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.return, modifiers: [])

            HStack(spacing: 8) {
                Text(coordinator.isLast ? "Press \(hotkeyDisplay) to finish" : "Press \(hotkeyDisplay) for the next step")
                Spacer()
                Button("Cancel", action: onClose)
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.cancelAction)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var arrowSymbol: String {
        if coordinator.isLast { return "checkmark" }
        return layoutDirection == .rightToLeft ? "arrow.left" : "arrow.right"
    }

    private func displayContent(_ step: Step) -> String {
        if step.isSensitive {
            return String(repeating: "•", count: max(8, min(28, step.content.count)))
        }
        return step.content
    }
}
