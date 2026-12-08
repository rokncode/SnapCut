import SwiftUI

struct SearchResultRow: View {
    let result: SearchResult
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 14) {
            iconCircle
            VStack(alignment: .leading, spacing: 2) {
                highlightedName
                if !result.snippet.snippetDescription.isEmpty {
                    Text(result.snippet.snippetDescription)
                        .font(.system(size: 12))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.85) : .secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if result.snippet.steps.count > 1 {
                StepBadge(count: result.snippet.steps.count, isSelected: isSelected)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? Color.accentColor : Color.clear)
        )
    }

    private var iconCircle: some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(isSelected ? .white : .accentColor)
            .frame(width: 32, height: 32)
            .background(
                Circle()
                    .fill(isSelected ? Color.white.opacity(0.18) : Color.accentColor.opacity(0.12))
            )
    }

    private var highlightedName: some View {
        let name = result.snippet.name
        let indices = Set(result.nameMatchIndices)
        var output = AttributedString()
        for (i, ch) in name.enumerated() {
            var piece = AttributedString(String(ch))
            if indices.contains(i) {
                piece.foregroundColor = isSelected ? .white : .accentColor
                piece.font = .system(size: 14, weight: .bold, design: .rounded)
            } else {
                piece.foregroundColor = isSelected ? .white : .primary
                piece.font = .system(size: 14, weight: .semibold, design: .rounded)
            }
            output += piece
        }
        return Text(output)
    }

    private var icon: String {
        if result.snippet.steps.contains(where: { $0.isSensitive }) { return "key.fill" }
        if result.snippet.steps.count > 1 { return "list.number" }
        return "bolt.fill"
    }
}
