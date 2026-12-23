import CryptoKit
import Foundation

/// A random 256-bit key in a form that people can write down.
///
/// Uses Crockford's Base32 alphabet, which leaves out letters that look like digits.
nonisolated struct RecoveryCode: Equatable, Sendable {
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    private static let byteCount = 32
    private static let characterCount = 52
    private static let groupLength = 4

    private let bytes: [UInt8]

    init() {
        bytes = SymmetricKey(size: .bits256).withUnsafeBytes(Array.init)
    }

    /// Accepts lower case, any separators and the usual mix-ups such as O for 0.
    init?(text: String) {
        let characters = text.uppercased()
            .replacing("O", with: "0").replacing("I", with: "1").replacing("L", with: "1")
            .filter { $0.isLetter || $0.isNumber }
        guard characters.count == Self.characterCount else { return nil }

        var bytes: [UInt8] = []
        var buffer = 0
        var bitCount = 0
        for character in characters {
            guard let value = Self.alphabet.firstIndex(of: character) else { return nil }
            buffer = (buffer << 5 | value) & 0xFFF
            bitCount += 5
            if bitCount >= 8 {
                bitCount -= 8
                bytes.append(UInt8(buffer >> bitCount & 0xFF))
            }
        }
        guard bytes.count == Self.byteCount else { return nil }
        self.bytes = bytes
    }

    var text: String {
        var characters: [Character] = []
        var buffer = 0
        var bitCount = 0
        for byte in bytes {
            buffer = (buffer << 8 | Int(byte)) & 0xFFFF
            bitCount += 8
            while bitCount >= 5 {
                bitCount -= 5
                characters.append(Self.alphabet[buffer >> bitCount & 0x1F])
            }
        }
        if bitCount > 0 { characters.append(Self.alphabet[buffer << (5 - bitCount) & 0x1F]) }

        return stride(from: 0, to: characters.count, by: Self.groupLength)
            .map { String(characters[$0..<min($0 + Self.groupLength, characters.count)]) }
            .joined(separator: "-")
    }

    var key: SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: bytes),
            info: Data("clipboard.recovery.v1".utf8),
            outputByteCount: 32
        )
    }
}
