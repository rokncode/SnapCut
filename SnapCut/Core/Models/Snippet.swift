import Foundation

struct Snippet: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var snippetDescription: String
    var tags: [String]
    var steps: [Step]
    var createdAt: Date
    var updatedAt: Date
    var lastUsedAt: Date?
    var useCount: Int

    init(
        id: UUID = UUID(),
        name: String,
        description: String = "",
        tags: [String] = [],
        steps: [Step] = []
    ) {
        self.id = id
        self.name = name
        self.snippetDescription = description
        self.tags = tags
        self.steps = steps
        let now = Date()
        self.createdAt = now
        self.updatedAt = now
        self.lastUsedAt = nil
        self.useCount = 0
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case snippetDescription = "description"
        case tags
        case steps
        case createdAt
        case updatedAt
        case lastUsedAt
        case useCount
    }
}
