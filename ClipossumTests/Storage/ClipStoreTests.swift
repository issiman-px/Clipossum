import Foundation
import Testing
@testable import Clipossum

struct ClipStoreTests {
    private let store: ClipStore

    init() throws {
        store = try ClipStore(url: nil)
    }

    private func save(_ texts: String..., limit: Int = 100) async throws {
        for text in texts { try await store.save(.sample(text), limit: limit) }
    }

    private func previews(_ query: String = "", filter: HistoryFilter = .all) async throws -> [String] {
        try await store.items(matching: query, filter: filter, limit: 100).map(\.preview)
    }

    @Test func newestClipComesFirst() async throws {
        try await save("eins", "zwei", "drei")
        #expect(try await previews() == ["drei", "zwei", "eins"])
    }

    @Test func sameTextIsStoredOnceAndMovesToTop() async throws {
        try await save("eins", "zwei", "eins")
        let items = try await store.items(matching: "", filter: .all, limit: 100)
        #expect(items.map(\.preview) == ["eins", "zwei"])
        #expect(items.first?.useCount == 2)
    }

    @Test func contentIsReturnedUnchanged() async throws {
        let draft = ClipDraft.sample("Grüße 👋\nZeile 2", rtf: Data([1, 0, 2]))
        let id = try await store.save(draft, limit: 100)
        #expect(try await store.content(of: id) == draft.content)
    }

    @Test(arguments: ["uber", "ÜBER", "stadt über", "adt"])
    func searchIgnoresCaseAccentsAndOrder(query: String) async throws {
        try await save("Über die Stadt", "Etwas anderes")
        #expect(try await previews(query) == ["Über die Stadt"])
    }

    @Test(arguments: ["%", "_", "'"])
    func specialCharactersAreSearchedLiterally(query: String) async throws {
        try await save("ohne", "mit \(query) Zeichen")
        #expect(try await previews(query) == ["mit \(query) Zeichen"])
    }

    @Test func filterReturnsOnlyMatchingKind() async throws {
        try await save("Text", "https://apple.com", "#FF0000")
        #expect(try await previews(filter: .kind(.link)) == ["https://apple.com"])
        #expect(try await previews(filter: .kind(.color)) == ["#FF0000"])
    }

    @Test func limitRemovesOldestButKeepsPinned() async throws {
        let pinned = try await store.save(.sample("wichtig"), limit: 2)
        try await store.setPinned(true, id: pinned)
        try await save("a", "b", "c", limit: 2)
        #expect(try await previews() == ["c", "b", "wichtig"])
        #expect(try await previews(filter: .pinned) == ["wichtig"])
    }

    @Test func retentionCountsFromLastUseAndKeepsPinned() async throws {
        let old = Date.now.addingTimeInterval(-1000)
        let pinned = try await store.save(.sample("angepinnt"), limit: 100, at: old)
        try await store.setPinned(true, id: pinned)
        let used = try await store.save(.sample("benutzt"), limit: 100, at: old)
        try await store.markUsed(used)
        try await store.save(.sample("alt"), limit: 100, at: old)

        try await store.deleteUnused(since: .now.addingTimeInterval(-500))
        #expect(try await previews() == ["benutzt", "angepinnt"])
    }

    @Test func historyOfEarlyVersionIsUpgraded() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "History.sqlite")
        try await ClipStore(url: url).save(.sample("alt"), limit: 100)
        try Database(url: url).executeScript("ALTER TABLE contents DROP COLUMN recognized")

        let upgraded = try ClipStore(url: url)
        let item = try #require(await upgraded.items(matching: "", filter: .all, limit: 1).first)
        #expect(try await upgraded.content(of: item.id)?.text == "alt")
    }

    @Test func clearingKeepsPinned() async throws {
        let pinned = try await store.save(.sample("wichtig"), limit: 100)
        try await store.setPinned(true, id: pinned)
        try await save("a", "b")
        try await store.deleteUnpinned()
        #expect(try await previews() == ["wichtig"])
    }

    @Test func deletedClipCanBeRestored() async throws {
        let draft = ClipDraft.sample("weg", rtf: Data([7]))
        let id = try await store.save(draft, limit: 100)
        try await store.setPinned(true, id: id)

        let deleted = try #require(await store.delete(id))
        #expect(try await store.count() == 0)
        #expect(try await store.content(of: id) == nil)

        let restoredID = try await store.restore(deleted)
        #expect(try await store.content(of: restoredID) == draft.content)
        #expect(try await previews(filter: .pinned) == ["weg"])
    }

    @Test func historySurvivesReopening() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "History.sqlite")

        try await ClipStore(url: url).save(.sample("bleibt"), limit: 100)
        let items = try await ClipStore(url: url).items(matching: "", filter: .all, limit: 10)
        #expect(items.map(\.preview) == ["bleibt"])
    }
}
