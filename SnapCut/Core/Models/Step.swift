import Foundation

struct Step: Identifiable, Codable, Hashable {
    let id: UUID
    var order: Int
    var label: String
    var content: String
    var isSensitive: Bool
    var copyBehavior: CopyBehavior

    init(
        id: UUID = UUID(),
        order: Int,
        label: String,
        content: String,
        isSensitive: Bool = false,
        copyBehavior: CopyBehavior = .immediate
    ) {
        self.id = id
        self.order = order
        self.label = label
        self.content = content
        self.isSensitive = isSensitive
        self.copyBehavior = copyBehavior
    }
}

enum CopyBehavior: String, Codable, Hashable, CaseIterable {
    case immediate
    case onAction
}
