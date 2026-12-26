import Foundation
import Testing
@testable import Clipossum

final class HistoryModelTests {
    private let suite = "tests-\(UUID().uuidString)"
    private let store: ClipStore
    private let model: HistoryModel

    init() async throws {
        store = try ClipStore(url: nil)
        let defaults = try #require(UserDefaults(suiteName: suite))
        model = HistoryModel(store: store, settings: AppSettings(defaults: defaults))
        for text in ["eins", "zwei", "drei"] { try await store.save(.sample(text), limit: 100) }
        await model.prepare(for: .none)
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    @Test func opensWithNewestClipSelected() {
        #expect(model.selectedItem?.preview == "drei")
    }

    @Test func selectionStopsAtBothEnds() {
        model.moveSelection(by: -1)
        #expect(model.selectedItem?.preview == "drei")
        model.moveSelection(by: 10)
        #expect(model.selectedItem?.preview == "eins")
    }

    @Test func deletingSelectsNextClip() async throws {
        try await model.delete(#require(model.selectedItem))
        #expect(model.items.map(\.preview) == ["zwei", "eins"])
        #expect(model.selectedItem?.preview == "zwei")
    }

    @Test func deletingLastClipSelectsPrevious() async throws {
        model.selectLast()
        try await model.delete(#require(model.selectedItem))
        #expect(model.selectedItem?.preview == "zwei")
    }

    @Test func undoBringsClipBack() async throws {
        try await model.delete(#require(model.selectedItem))
        await model.undoDelete()
        #expect(model.items.map(\.preview) == ["drei", "zwei", "eins"])
        #expect(model.selectedItem?.preview == "drei")
        #expect(model.canUndoDelete == false)
    }

    @Test func numberChoosesMatchingRow() {
        var chosen: String?
        model.onChoose = { item, _ in chosen = item.preview }
        model.choose(at: 1)
        #expect(chosen == "zwei")
        model.choose(at: 8)
        #expect(chosen == "zwei")
    }

    @Test func returnPastesMarkedClipsInOrder() throws {
        var pasted: [String] = []
        model.onPasteQueue = { pasted = $0.map(\.preview) }
        for index in [2, 0, 1, 0] { model.toggleQueued(model.items[index]) }
        #expect(model.queuePosition(of: model.items[1]) == 2)
        model.confirm()
        #expect(pasted == ["eins", "zwei"])
    }

    @Test func deletedClipLeavesQueue() async {
        model.toggleQueued(model.items[0])
        await model.delete(model.items[0])
        #expect(model.queue.isEmpty)
    }

    @Test func nothingIsPastedWithoutTarget() {
        #expect(model.willPaste == false)
    }

    @Test func appFilterFollowsSelectedClip() async throws {
        let mail = ClipSource(bundleID: "com.example.mail", name: "Mail")
        try await store.save(.sample("vier", source: mail), limit: 100)
        await model.prepare(for: .none)

        model.toggleAppFilter()
        await model.reload()
        #expect(model.items.map(\.preview) == ["vier"])

        model.toggleAppFilter()
        await model.reload()
        #expect(model.items.count == 4)
    }

    @Test func openingAgainShowsAllApps() async {
        model.toggleAppFilter()
        await model.prepare(for: .none)
        #expect(model.appID == nil)
    }

    @Test func filtersWrapAround() {
        #expect(HistoryFilter.all.advanced(by: -1) == .kind(.file))
        #expect(HistoryFilter.kind(.file).advanced(by: 1) == .all)
    }
}
