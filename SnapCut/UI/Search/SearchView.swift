import SwiftUI

struct SearchView: View {
    let vault: VaultManager
    var onSelect: (Snippet) -> Void
    var onDismiss: () -> Void
    var onRequestNew: () -> Void

    @State private var query: String = ""
    @State private var selectedIndex: Int = 0
    @FocusState private var isFocused: Bool

    private var results: [SearchResult] {
        SearchService.search(query, in: vault.snippets)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.25)
            content
            Divider().opacity(0.25)
            footer
        }
        .frame(width: 640, height: 420)
        .snapCutGlass(cornerRadius: 16)
        .onAppear { isFocused = true }
        .onChange(of: query) { _, _ in selectedIndex = 0 }
        .onKeyPress(.upArrow) {
            if results.isEmpty { return .ignored }
            selectedIndex = max(0, selectedIndex - 1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            if results.isEmpty { return .ignored }
            selectedIndex = min(results.count - 1, selectedIndex + 1)
            return .handled
        }
        .onKeyPress(.escape) { onDismiss(); return .handled }
        .onKeyPress(keys: [KeyEquivalent("n")], phases: .down) { press in
            if press.modifiers.contains(.command) {
                onRequestNew()
                return .handled
            }
            return .ignored
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("Search snippets…", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 22, weight: .regular, design: .rounded))
                .focused($isFocused)
                .onSubmit(activateSelection)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private var content: some View {
        if results.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: query.isEmpty ? "scissors" : "magnifyingglass")
                    .font(.system(size: 32))
                    .foregroundStyle(.tertiary)
                Text(query.isEmpty ? "No snippets yet" : "No results")
                    .foregroundStyle(.secondary)
                if query.isEmpty {
                    Button("New Snippet") { onRequestNew() }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(results.enumerated()), id: \.element.id) { idx, result in
                            SearchResultRow(result: result, isSelected: idx == selectedIndex)
                                .id(result.id)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedIndex = idx
                                    activateSelection()
                                }
                                .onHover { hovering in
                                    if hovering { selectedIndex = idx }
                                }
                        }
                    }
                    .padding(8)
                }
                .onChange(of: selectedIndex) { _, new in
                    guard new < results.count else { return }
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo(results[new].id, anchor: .center)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            hint("⌘N", "New")
            hint("↑↓", "Navigate")
            hint("⏎", "Select")
            Spacer()
            hint("Esc", "Close")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func hint(_ key: String, _ label: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: key)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
            Text(label)
        }
    }

    private func activateSelection() {
        guard selectedIndex < results.count else { return }
        onSelect(results[selectedIndex].snippet)
    }
}
