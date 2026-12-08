import Testing
import Foundation
import CryptoKit
@testable import SnapCut

struct CryptoServiceTests {
    @Test func roundTrip() throws {
        let key = CryptoService.generateKey()
        let plaintext = Data("hello, snapcut".utf8)
        let encrypted = try CryptoService.encrypt(plaintext, with: key)
        let decrypted = try CryptoService.decrypt(encrypted, with: key)
        #expect(decrypted == plaintext)
    }

    @Test func wrongKeyFailsToDecrypt() throws {
        let k1 = CryptoService.generateKey()
        let k2 = CryptoService.generateKey()
        let encrypted = try CryptoService.encrypt(Data("secret".utf8), with: k1)
        #expect(throws: (any Error).self) {
            _ = try CryptoService.decrypt(encrypted, with: k2)
        }
    }

    @Test func tamperedDataFailsToDecrypt() throws {
        let key = CryptoService.generateKey()
        var encrypted = try CryptoService.encrypt(Data("secret".utf8), with: key)
        encrypted[encrypted.count - 1] ^= 0xFF
        #expect(throws: (any Error).self) {
            _ = try CryptoService.decrypt(encrypted, with: key)
        }
    }
}

struct SearchServiceTests {
    private func mk(_ name: String, desc: String = "", tags: [String] = [], steps: Int = 1) -> Snippet {
        var s = Snippet(name: name, description: desc, tags: tags)
        s.steps = (0..<steps).map { Step(order: $0, label: "S\($0)", content: "x") }
        return s
    }

    @Test func emptyQueryReturnsAll() {
        let snippets = [mk("alpha"), mk("beta")]
        let results = SearchService.search("", in: snippets)
        #expect(results.count == 2)
    }

    @Test func prefixOutranksContains() {
        let snippets = [
            mk("apricot deploy"),
            mk("docker"),
            mk("deploy-prod"),
        ]
        let results = SearchService.search("dep", in: snippets)
        #expect(results.first?.snippet.name == "deploy-prod")
    }

    @Test func tagMatches() {
        let snippets = [
            mk("zzz", tags: ["password", "ssh"]),
            mk("aaa"),
        ]
        let results = SearchService.search("pass", in: snippets)
        #expect(results.first?.snippet.name == "zzz")
    }

    @Test func fuzzyOrderedCharsMatch() {
        let snippets = [mk("kubernetes-restart")]
        let results = SearchService.search("kbrt", in: snippets)
        #expect(results.first?.snippet.name == "kubernetes-restart")
    }

    @Test func noMatchYieldsEmpty() {
        let snippets = [mk("alpha")]
        let results = SearchService.search("zzz", in: snippets)
        #expect(results.isEmpty)
    }
}

@MainActor
struct VaultManagerTests {
    private func tempURL() -> URL {
        URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("snapcut-test-\(UUID().uuidString).snap")
    }

    @Test func saveAndLoadRoundTrip() throws {
        let key = CryptoService.generateKey()
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }

        let v1 = VaultManager(key: key, fileURL: url)
        var snippet = Snippet(name: "alpha", description: "desc", tags: ["a"])
        snippet.steps = [
            Step(order: 0, label: "cmd", content: "ssh user@host"),
            Step(order: 1, label: "pw", content: "hunter2", isSensitive: true),
        ]
        try v1.upsert(snippet)

        let v2 = VaultManager(key: key, fileURL: url)
        try v2.load()
        #expect(v2.snippets.count == 1)
        #expect(v2.snippets.first?.name == "alpha")
        #expect(v2.snippets.first?.steps.count == 2)
        #expect(v2.snippets.first?.steps.last?.isSensitive == true)
        #expect(v2.snippets.first?.steps.last?.content == "hunter2")
    }

    @Test func wrongKeyFailsToLoad() throws {
        let key = CryptoService.generateKey()
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }

        let v1 = VaultManager(key: key, fileURL: url)
        try v1.upsert(Snippet(name: "x", steps: [Step(order: 0, label: "L", content: "c")]))

        let v2 = VaultManager(key: CryptoService.generateKey(), fileURL: url)
        #expect(throws: (any Error).self) { try v2.load() }
    }

    @Test func deleteRemovesSnippet() throws {
        let key = CryptoService.generateKey()
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }

        let vault = VaultManager(key: key, fileURL: url)
        let s = try vault.upsert(Snippet(name: "x", steps: [Step(order: 0, label: "L", content: "c")]))
        try vault.delete(id: s.id)
        #expect(vault.snippets.isEmpty)
    }
}

struct MultiStepCoordinatorTests {
    @Test @MainActor func advancesAndStopsAtLast() {
        let snippet = Snippet(
            name: "x",
            steps: [
                Step(order: 0, label: "a", content: "1"),
                Step(order: 1, label: "b", content: "2"),
            ]
        )
        let c = MultiStepCoordinator()
        c.start(snippet)
        #expect(c.currentStepIndex == 0)
        #expect(c.advance() == true)
        #expect(c.currentStepIndex == 1)
        #expect(c.isLast)
        #expect(c.advance() == false)
    }
}
