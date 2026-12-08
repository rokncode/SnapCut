import SwiftUI

private enum EditorTarget: Identifiable {
    case new
    case edit(Snippet)

    var id: String {
        switch self {
        case .new:           return "new"
        case .edit(let s):   return s.id.uuidString
        }
    }

    var snippet: Snippet? {
        if case .edit(let s) = self { return s }
        return nil
    }
}

struct SnippetListView: View {
    @Bindable var vault: VaultManager
    @State private var query: String = ""
    @State private var selection: Snippet.ID?
    @State private var editorTarget: EditorTarget?

    private var filtered: [Snippet] {
        if query.isEmpty {
            return vault.snippets.sorted { $0.updatedAt > $1.updatedAt }
        }
        return SearchService.search(query, in: vault.snippets).map(\.snippet)
    }

    private var selected: Snippet? {
        guard let selection else { return nil }
        return vault.snippets.first { $0.id == selection }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(filtered) { snippet in
                    SnippetRow(snippet: snippet)
                        .tag(snippet.id)
                        .contextMenu {
                            Button("Edit") { editorTarget = .edit(snippet) }
                            Button("Delete", role: .destructive) {
                                try? vault.delete(id: snippet.id)
                            }
                        }
                }
            }
            .searchable(text: $query, prompt: Text("Search"))
            .listStyle(.sidebar)
            .frame(minWidth: 280)
            .navigationTitle("SnapCut")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editorTarget = .new
                    } label: {
                        Label("New", systemImage: "plus")
                    }
                }
            }
        } detail: {
            if let snippet = selected {
                SnippetDetailView(
                    snippet: snippet,
                    onEdit: { editorTarget = .edit(snippet) },
                    onDelete: {
                        try? vault.delete(id: snippet.id)
                        selection = nil
                    }
                )
            } else {
                ContentUnavailableView(
                    "Select a snippet",
                    systemImage: "scissors",
                    description: Text("Or create a new one with +")
                )
            }
        }
        .sheet(item: $editorTarget) { target in
            SnippetEditorView(
                initial: target.snippet,
                vault: vault,
                onSave: { saved in
                    selection = saved.id
                    editorTarget = nil
                },
                onCancel: { editorTarget = nil }
            )
        }
    }
}

private struct SnippetRow: View {
    let snippet: Snippet
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(snippet.name).font(.system(.body, design: .rounded).weight(.medium))
                if !snippet.snippetDescription.isEmpty {
                    Text(snippet.snippetDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if snippet.steps.count > 1 {
                Text(verbatim: "\(snippet.steps.count)")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.12), in: Capsule())
            }
        }
        .padding(.vertical, 2)
    }
}

private struct SnippetDetailView: View {
    let snippet: Snippet
    var onEdit: () -> Void
    var onDelete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(snippet.name).font(.largeTitle.bold())
                        if !snippet.snippetDescription.isEmpty {
                            Text(snippet.snippetDescription).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Edit", action: onEdit).buttonStyle(.borderedProminent)
                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                }

                if !snippet.tags.isEmpty {
                    HStack {
                        ForEach(snippet.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.tint.opacity(0.15), in: Capsule())
                        }
                    }
                }

                Divider()
                Text("Steps").font(.headline)
                ForEach(snippet.steps) { step in
                    StepDetailCard(step: step)
                }

                metaFooter
            }
            .padding(24)
        }
    }

    private var metaFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            Divider()
            Text("Created: \(snippet.createdAt.formatted(date: .abbreviated, time: .shortened))")
            Text("Last edited: \(snippet.updatedAt.formatted(date: .abbreviated, time: .shortened))")
            if let last = snippet.lastUsedAt {
                Text("Last used: \(last.formatted(date: .abbreviated, time: .shortened)) — \(snippet.useCount)×")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

private struct StepDetailCard: View {
    let step: Step
    @State private var revealed: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(step.label).font(.headline)
                if step.isSensitive {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { revealed.toggle() }
                } label: {
                    Image(systemName: revealed ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
                .help(revealed ? Text("Hide") : Text("Show"))

                Button {
                    ClipboardService.shared.copy(step.content, autoClearAfter: 30)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
                .help(Text("Copy"))
            }

            Button {
                withAnimation(.easeInOut(duration: 0.15)) { revealed.toggle() }
            } label: {
                contentBody
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var contentBody: some View {
        if revealed {
            Text(step.content)
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                .textSelection(.enabled)
        } else {
            HStack(spacing: 8) {
                Image(systemName: "eye.slash")
                    .foregroundStyle(.secondary)
                Text("Click to reveal")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .font(.system(.body, design: .monospaced))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.secondary.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4]))
            )
            .contentShape(Rectangle())
        }
    }
}
