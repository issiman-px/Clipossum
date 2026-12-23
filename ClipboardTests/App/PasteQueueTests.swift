import Foundation
import Testing
@testable import Clipboard

struct PasteQueueTests {
    private final class Log { var events: [String] = [] }
    private let log = Log()

    private func item(_ id: Int64) -> ClipItem {
        ClipItem(
            id: id, kind: .text, preview: "\(id)", lastUsedAt: .now, isPinned: false,
            sourceBundleID: nil, sourceName: nil, byteCount: 1, useCount: 1
        )
    }

    @Test func pastesInMarkedOrder() async {
        let queue = PasteQueue { [log] in log.events.append($0.preview); return true }
        queue.start(with: [item(3), item(1), item(2)])
        for _ in 1...3 { await queue.pasteNext().value }
        #expect(log.events == ["3", "1", "2"])
        #expect(queue.items.isEmpty)

        await queue.pasteNext().value
        #expect(log.events.count == 3)
    }

    @Test func quickPressesNeverOverlap() async {
        let queue = PasteQueue { [log] item in
            log.events.append("start \(item.preview)")
            try? await Task.sleep(for: .milliseconds(20))
            log.events.append("end \(item.preview)")
            return true
        }
        queue.start(with: [item(1), item(2)])
        queue.pasteNext()
        await queue.pasteNext().value
        #expect(log.events == ["start 1", "end 1", "start 2", "end 2"])
    }

    @Test func missingClipsAreSkipped() async {
        let queue = PasteQueue { [log] in
            guard $0.id != 1 else { return false }
            log.events.append($0.preview)
            return true
        }
        queue.start(with: [item(1), item(2), item(3)])
        await queue.pasteNext().value
        #expect(log.events == ["2"])
        #expect(queue.items.map(\.id) == [3])
    }

    @Test func reportsStartAndEndOnly() async {
        let queue = PasteQueue { _ in true }
        queue.onActivityChange = { [log] in log.events.append(queue.items.isEmpty ? "idle" : "active") }
        queue.start(with: [item(1), item(2)])
        for _ in 1...2 { await queue.pasteNext().value }
        #expect(log.events == ["active", "idle"])
    }
}
