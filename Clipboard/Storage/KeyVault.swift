import CryptoKit
import Foundation

/// Stores the master key of an encrypted history.
///
/// The key is wrapped with ML-KEM-1024, the strongest level of the post-quantum standard FIPS 203.
/// The private half never leaves the Secure Enclave, so a copied file is useless on any other Mac.
/// A recovery code can wrap the same key a second time.
nonisolated struct KeyVault: Sendable {
    enum VaultError: LocalizedError, Equatable {
        /// The key belongs to another Mac, or this Mac was erased.
        case unusableKey(hasRecoveryCode: Bool)
        case wrongRecoveryCode

        var errorDescription: String? {
            switch self {
            case .unusableKey: String(localized: "This Mac cannot decrypt the history.")
            case .wrongRecoveryCode: String(localized: "The recovery code is not correct.")
            }
        }
    }

    private struct Envelope: Codable {
        var version = 1
        let enclaveKey: Data
        let encapsulatedSecret: Data
        let sealedMasterKey: Data
        var recoverySealedMasterKey: Data?
    }

    let url: URL

    /// The key file lies next to the history it belongs to.
    init(historyURL: URL) {
        url = historyURL.deletingPathExtension().appendingPathExtension("key")
    }

    static var isSupported: Bool { SecureEnclave.isAvailable }

    var hasRecoveryCode: Bool { (try? readEnvelope())?.recoverySealedMasterKey != nil }

    func createKey() throws -> SymmetricKey {
        let masterKey = SymmetricKey(size: .bits256)
        try write(Self.envelope(for: masterKey))
        return masterKey
    }

    func loadKey() throws -> SymmetricKey {
        let envelope = try readEnvelope()
        do {
            let enclaveKey = try SecureEnclave.MLKEM1024.PrivateKey(dataRepresentation: envelope.enclaveKey)
            let secret = try enclaveKey.decapsulate(envelope.encapsulatedSecret)
            return try Self.unwrap(envelope.sealedMasterKey, with: Self.wrappingKey(from: secret))
        } catch {
            throw VaultError.unusableKey(hasRecoveryCode: envelope.recoverySealedMasterKey != nil)
        }
    }

    func deleteKey() throws {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return }
        try FileManager.default.removeItem(at: url)
    }

    // MARK: - Recovery

    /// Replaces any earlier code. The code itself is not stored anywhere.
    func createRecoveryCode() throws -> RecoveryCode {
        let masterKey = try loadKey()
        let code = RecoveryCode()
        var envelope = try readEnvelope()
        envelope.recoverySealedMasterKey = try Self.wrap(masterKey, with: code.key)
        try write(envelope)
        return code
    }

    /// Binds the history to the Secure Enclave of this Mac. The code stays valid.
    func recover(with code: RecoveryCode) throws {
        guard let sealedKey = try readEnvelope().recoverySealedMasterKey,
              let masterKey = try? Self.unwrap(sealedKey, with: code.key) else {
            throw VaultError.wrongRecoveryCode
        }
        var envelope = try Self.envelope(for: masterKey)
        envelope.recoverySealedMasterKey = sealedKey
        try write(envelope)
    }

    // MARK: - Helpers

    private func readEnvelope() throws -> Envelope {
        try PropertyListDecoder().decode(Envelope.self, from: Data(contentsOf: url))
    }

    private func write(_ envelope: Envelope) throws {
        try PropertyListEncoder().encode(envelope).write(to: url, options: .atomic)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o600], ofItemAtPath: url.path(percentEncoded: false)
        )
    }

    private static func envelope(for masterKey: SymmetricKey) throws -> Envelope {
        let enclaveKey = try SecureEnclave.MLKEM1024.PrivateKey()
        let encapsulation = try enclaveKey.publicKey.encapsulate()
        return Envelope(
            enclaveKey: enclaveKey.dataRepresentation,
            encapsulatedSecret: encapsulation.encapsulated,
            sealedMasterKey: try wrap(masterKey, with: wrappingKey(from: encapsulation.sharedSecret))
        )
    }

    private static func wrap(_ masterKey: SymmetricKey, with key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.seal(masterKey.withUnsafeBytes { Data($0) }, using: key)
        guard let combined = box.combined else { throw CryptoKitError.incorrectParameterSize }
        return combined
    }

    private static func unwrap(_ data: Data, with key: SymmetricKey) throws -> SymmetricKey {
        try SymmetricKey(data: AES.GCM.open(AES.GCM.SealedBox(combined: data), using: key))
    }

    private static func wrappingKey(from secret: SymmetricKey) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: secret, info: Data("clipboard.wrap.v1".utf8), outputByteCount: 32)
    }
}
