import CryptoKit
import Foundation
import Testing
@testable import Clipossum

final class EncryptionTests {
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private var url: URL { folder.appending(path: "History.sqlite") }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    /// Searches every file, so leftovers in the write-ahead log are found as well.
    private func filesContain(_ text: String) throws -> Bool {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).contains {
            try Data(contentsOf: $0).range(of: Data(text.utf8)) != nil
        }
    }

    @Test func cipherRejectsWrongKeyAndMovedFields() throws {
        let cipher = ContentCipher(masterKey: SymmetricKey(size: .bits256))
        let sealed = try cipher.seal(Data("geheim".utf8), context: "text.1")
        #expect(try cipher.open(sealed, context: "text.1") == Data("geheim".utf8))
        #expect(throws: CryptoKitError.self) { try cipher.open(sealed, context: "text.2") }

        let other = ContentCipher(masterKey: SymmetricKey(size: .bits256))
        #expect(throws: CryptoKitError.self) { try other.open(sealed, context: "text.1") }
    }

    @Test(.enabled(if: KeyVault.isSupported))
    func encryptingHidesExistingContentAndKeepsItUsable() async throws {
        let store = try ClipStore(url: url)
        let draft = ClipDraft.sample("Streng geheimer Text", rtf: Data("Formatierung".utf8))
        let id = try await store.save(draft, limit: 100)
        try await store.setPinned(true, id: id)
        try await store.save(.sample("https://apple.com"), limit: 100)
        #expect(try filesContain("geheimer"))

        try await store.setEncrypted(true)
        for text in ["geheimer", "Formatierung", "apple.com", "com.example.app"] {
            #expect(try filesContain(text) == false)
        }

        // A second store has to unlock everything from the key file alone.
        let reopened = try ClipStore(url: url)
        #expect(await reopened.isEncrypted)
        let found = try await reopened.items(matching: "GEHEIM text", filter: .all, limit: 10)
        let item = try #require(found.first)
        #expect(found.count == 1)
        #expect(item.isPinned)
        #expect(try await reopened.content(of: item.id) == draft.content)
    }

    @Test(.enabled(if: KeyVault.isSupported), arguments: [false, true])
    func appsCanBeListedAndFiltered(isEncrypted: Bool) async throws {
        let store = try ClipStore(url: url)
        try await store.setEncrypted(isEncrypted)
        let safari = ClipSource(bundleID: "safari", name: "Safari")
        let mail = ClipSource(bundleID: "mail", name: "Mail")
        for (text, source) in [("eins", safari), ("zwei", mail), ("drei", safari)] {
            try await store.save(.sample(text, source: source), limit: 100)
        }
        try await store.save(.sample("ohne", source: ClipSource()), limit: 100)

        #expect(try await store.sourceApps() == [
            SourceApp(id: "mail", name: "Mail", clipCount: 1), SourceApp(id: "safari", name: "Safari", clipCount: 2)
        ])
        let clips = try await store.items(matching: "", filter: .all, appIDs: ["safari"], limit: 10)
        #expect(clips.map(\.preview) == ["drei", "eins"])
        #expect(try await store.items(matching: "zwei", filter: .all, appIDs: ["safari"], limit: 10).isEmpty)
        #expect(try await store.items(matching: "", filter: .all, appIDs: [], limit: 10).isEmpty)
    }

    @Test(.enabled(if: KeyVault.isSupported))
    func encryptedStoreStillMergesDuplicates() async throws {
        let store = try ClipStore(url: url)
        try await store.setEncrypted(true)
        for text in ["eins", "zwei", "eins"] { try await store.save(.sample(text), limit: 100) }
        let items = try await store.items(matching: "", filter: .all, limit: 10)
        #expect(items.map(\.preview) == ["eins", "zwei"])
    }

    @Test(.enabled(if: KeyVault.isSupported))
    func decryptingRemovesKey() async throws {
        let store = try ClipStore(url: url)
        try await store.save(.sample("bleibt"), limit: 100)
        try await store.setEncrypted(true)
        try await store.setEncrypted(false)

        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "History.key").path) == false)
        let items = try await ClipStore(url: url).items(matching: "bleibt", filter: .all, limit: 10)
        #expect(items.count == 1)
    }

    @Test func recoveryCodeSurvivesHandwriting() throws {
        let code = RecoveryCode()
        #expect(code.text.count == 64)
        #expect(RecoveryCode(text: code.text) == code)
        let sloppy = code.text.lowercased().replacing("-", with: " ").replacing("0", with: "o").replacing("1", with: "l")
        #expect(RecoveryCode(text: sloppy) == code)
        #expect(RecoveryCode(text: String(code.text.dropLast())) == nil)
        #expect(RecoveryCode() != code)
    }

    /// Replacing the enclave part has the same effect as copying the files to another Mac.
    @Test(.enabled(if: KeyVault.isSupported))
    func recoveryCodeOpensHistoryOnAnotherMac() async throws {
        let store = try ClipStore(url: url)
        try await store.save(.sample("mitgenommen"), limit: 100)
        try await store.setEncrypted(true)
        let code = try #require(await store.createRecoveryCode())
        #expect(await store.hasRecoveryCode)

        let vault = KeyVault(historyURL: url)
        var file = try #require(
            PropertyListSerialization.propertyList(from: Data(contentsOf: vault.url), format: nil) as? [String: Any]
        )
        file["enclaveKey"] = Data([1, 2, 3])
        try PropertyListSerialization.data(fromPropertyList: file, format: .binary, options: 0).write(to: vault.url)

        #expect(throws: KeyVault.VaultError.unusableKey(hasRecoveryCode: true)) { try ClipStore(url: self.url) }
        #expect(throws: KeyVault.VaultError.wrongRecoveryCode) { try vault.recover(with: RecoveryCode()) }

        try vault.recover(with: code)
        let recovered = try ClipStore(url: url)
        #expect(try await recovered.items(matching: "mitgenommen", filter: .all, limit: 10).count == 1)
        #expect(await recovered.hasRecoveryCode)
    }

    @Test(.enabled(if: KeyVault.isSupported))
    func textInImagesIsEncryptedAndSearchable() async throws {
        let store = try ClipStore(url: url)
        try await store.setEncrypted(true)
        let draft = ClipDraft(
            kind: .image, content: ClipContent(image: Data([1, 2])), preview: "Bild", searchText: "bild",
            thumbnail: nil, source: ClipSource()
        )
        let id = try await store.save(draft, limit: 100)
        try await store.setRecognizedText("Kontonummer", for: id)
        #expect(try filesContain("ontonummer") == false)
        #expect(try await store.items(matching: "kontonummer", filter: .all, limit: 10).count == 1)
    }

    @Test(.enabled(if: KeyVault.isSupported))
    func missingKeyIsReported() async throws {
        let store = try ClipStore(url: url)
        try await store.setEncrypted(true)
        try FileManager.default.removeItem(at: folder.appending(path: "History.key"))
        #expect(throws: CocoaError.self) { try ClipStore(url: self.url) }
    }
}
