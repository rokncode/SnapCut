import Foundation
import CryptoKit

enum CryptoError: Error {
    case encryptionFailed
    case decryptionFailed
    case invalidData
}

enum CryptoService {
    nonisolated static func encrypt(_ data: Data, with key: SymmetricKey) throws -> Data {
        let sealed = try AES.GCM.seal(data, using: key)
        guard let combined = sealed.combined else { throw CryptoError.encryptionFailed }
        return combined
    }

    nonisolated static func decrypt(_ data: Data, with key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(box, using: key)
    }

    nonisolated static func generateKey() -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }
}
