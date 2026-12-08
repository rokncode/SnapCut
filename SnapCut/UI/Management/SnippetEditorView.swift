import SwiftUI

struct SnippetEditorView: View {
    let initial: Snippet?
    let vault: VaultManager
    var onSave: (Snippet) -> Void
    var onCancel: () -> Void

    @State private var name: String
    @State private var snippetDescription: String
    @State private var tagsText: String
    @State private var steps: [Step]
    @State private var error: String?

    init(
        initial: Snippet?,
        vault: VaultManager,
        onSave: @escaping (Snippet) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.initial = initial
        self.vault = vault
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: initial?.name ?? "")
        _snippetDescription = State(initialValue: initial?.snippetDescription ?? "")
        _tagsText = State(initialValue: initial?.tags.joined(separator: ", ") ?? "")
        _steps = State(initialValue: initial?.steps ?? [
            Step(order: 0, label: "Step 1", content: "")
        ])
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && steps.contains { !$0.content.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Form {
                Section("Basics") {
                    TextField("Name", text: $name)
                    TextField("Description", text: $snippetDescription, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Tags (comma separated)", text: $tagsText)
                }
                Section("Steps") {
                    ForEach($steps) { $step in
                        StepEditorView(step: $step, onDelete: { delete(step) })
                    }
                    Button {
                        steps.append(
                            Step(order: steps.count,
                                 label: "Step \(steps.count + 1)",
                                 content: "")
                        )
                    } label: {
                        Label("Add step", systemImage: "plus")
                    }
                }
                if let error {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 560, height: 620)
    }

    private var toolbar: some View {
        HStack {
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
            Spacer()
            Text(initial == nil ? "New Snippet" : "Edit Snippet")
                .font(.headline)
            Spacer()
            Button("Save", action: save)
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
        }
        .padding()
        .background(.bar)
    }

    private func delete(_ step: Step) {
        steps.removeAll { $0.id == step.id }
        for i in steps.indices { steps[i].order = i }
    }

    private func save() {
        var s = initial ?? Snippet(name: name)
        s.name = name.trimmingCharacters(in: .whitespaces)
        s.snippetDescription = snippetDescription.trimmingCharacters(in: .whitespaces)
        s.tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var ordered = steps
        for i in ordered.indices { ordered[i].order = i }
        s.steps = ordered
        s.updatedAt = Date()
        do {
            let saved = try vault.upsert(s)
            onSave(saved)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
