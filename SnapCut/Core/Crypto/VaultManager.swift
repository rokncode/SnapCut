import Foundation
import CryptoKit
import Observation

@MainActor
@Observable
final class VaultManager {
    private(set) var snippets: [Snippet] = []
    private(set) var lastError: String?

    private let key: SymmetricKey
    private let fileURL: URL

    init(key: SymmetricKey, fileURL: URL) {
        self.key = key
        self.fileURL = fileURL
    }

    nonisolated static func defaultURL() throws -> URL {
        let fm = FileManager.default
        let appSupport = try fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = appSupport.appendingPathComponent("SnapCut", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("vault.snap")
    }

    func load() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            snippets = []
            return
        }
        let encrypted = try Data(contentsOf: fileURL)
        let decrypted = try CryptoService.decrypt(encrypted, with: key)
        let payload = try JSONDecoder.snapCut.decode(VaultPayload.self, from: decrypted)
        snippets = payload.snippets
    }

    func save() throws {
        let payload = VaultPayload(version: 1, snippets: snippets)
        let json = try JSONEncoder.snapCut.encode(payload)
        let encrypted = try CryptoService.encrypt(json, with: key)
        try encrypted.write(to: fileURL, options: [.atomic])
    }

    @discardableResult
    func upsert(_ snippet: Snippet) throws -> Snippet {
        var s = snippet
        s.updatedAt = Date()
        if let idx = snippets.firstIndex(where: { $0.id == s.id }) {
            snippets[idx] = s
        } else {
            snippets.append(s)
        }
        try save()
        return s
    }

    func delete(id: UUID) throws {
        snippets.removeAll { $0.id == id }
        try save()
    }

    func recordUsage(id: UUID) {
        guard let idx = snippets.firstIndex(where: { $0.id == id }) else { return }
        snippets[idx].lastUsedAt = Date()
        snippets[idx].useCount += 1
        do { try save() } catch { lastError = error.localizedDescription }
    }
}

private struct VaultPayload: Codable {
    let version: Int
    let snippets: [Snippet]
}

extension JSONEncoder {
    nonisolated static var snapCut: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

extension JSONDecoder {
    nonisolated static var snapCut: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
