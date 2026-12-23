import CryptoKit
import Foundation

/// Encrypts single database fields with AES-256-GCM.
///
/// Symmetric encryption with 256-bit keys is considered safe against quantum computers:
/// the best known attack still needs about 2^128 steps.
nonisolated struct ContentCipher: Sendable {
    private let contentKey: SymmetricKey
    private let fingerprintKey: SymmetricKey

    init(masterKey: SymmetricKey) {
        contentKey = Self.derive("content", from: masterKey)
        fingerprintKey = Self.derive("fingerprint", from: masterKey)
    }

    /// `context` ties the result to its place in the database, so fields cannot be swapped.
    func seal(_ data: Data, context: String) throws -> Data {
        let box = try AES.GCM.seal(data, using: contentKey, authenticating: Data(context.utf8))
        guard let combined = box.combined else { throw CryptoKitError.incorrectParameterSize }
        return combined
    }

    func open(_ data: Data, context: String) throws -> Data {
        try AES.GCM.open(AES.GCM.SealedBox(combined: data), using: contentKey, authenticating: Data(context.utf8))
    }

    /// A plain hash would let others test whether a known text was copied. A keyed one does not.
    func fingerprint(_ plainFingerprint: String) -> String {
        let code = HMAC<SHA256>.authenticationCode(for: Data(plainFingerprint.utf8), using: fingerprintKey)
        return Data(code).base64EncodedString()
    }

    private static func derive(_ purpose: String, from key: SymmetricKey) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: key, info: Data("clipboard.\(purpose).v1".utf8), outputByteCount: 32)
    }
}
