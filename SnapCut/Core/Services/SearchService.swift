import Foundation

struct SearchResult: Identifiable, Hashable {
    let snippet: Snippet
    let score: Double
    let nameMatchIndices: [Int]
    var id: UUID { snippet.id }
}

enum SearchService {
    nonisolated static func search(_ query: String, in snippets: [Snippet]) -> [SearchResult] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty {
            return snippets
                .sorted {
                    let a = $0.lastUsedAt ?? $0.updatedAt
                    let b = $1.lastUsedAt ?? $1.updatedAt
                    return a > b
                }
                .map { SearchResult(snippet: $0, score: 1, nameMatchIndices: []) }
        }
        var out: [SearchResult] = []
        for snippet in snippets {
            let nameLower = snippet.name.lowercased()
            let nameScore = matchScore(q, in: nameLower) * 0.5
            let tagScore = (snippet.tags.map { matchScore(q, in: $0.lowercased()) }.max() ?? 0) * 0.3
            let descScore = matchScore(q, in: snippet.snippetDescription.lowercased()) * 0.2
            let recency = recencyBoost(for: snippet) * 0.1
            let total = nameScore + tagScore + descScore + recency
            if total > 0 {
                let indices = matchIndices(q, in: nameLower)
                out.append(SearchResult(snippet: snippet, score: total, nameMatchIndices: indices))
            }
        }
        return out.sorted { $0.score > $1.score }
    }

    private nonisolated static func matchScore(_ query: String, in text: String) -> Double {
        if text.isEmpty || query.isEmpty { return 0 }
        if text.hasPrefix(query) { return 1.0 }
        if text.contains(query) { return 0.7 }
        var ti = text.startIndex
        for c in query {
            guard let idx = text[ti...].firstIndex(of: c) else { return 0 }
            ti = text.index(after: idx)
        }
        return 0.4
    }

    private nonisolated static func matchIndices(_ query: String, in text: String) -> [Int] {
        var indices: [Int] = []
        var start = text.startIndex
        for c in query {
            guard let idx = text[start...].firstIndex(of: c) else { return [] }
            indices.append(text.distance(from: text.startIndex, to: idx))
            start = text.index(after: idx)
        }
        return indices
    }

    private nonisolated static func recencyBoost(for snippet: Snippet) -> Double {
        guard let last = snippet.lastUsedAt else { return 0 }
        let hours = -last.timeIntervalSinceNow / 3600
        return max(0, 1 - hours / (24 * 7))
    }
}
