import AppKit
import Testing
@testable import Clipboard

final class ClipboardMonitorTests {
    private let pasteboard = NSPasteboard.withUniqueName()
    private var changes = 0

    isolated deinit {
        pasteboard.releaseGlobally()
    }

    @Test func reportsEachChangeOnce() async {
        let monitor = ClipboardMonitor(pasteboard: pasteboard) { self.changes += 1 }
        await monitor.poll()
        #expect(changes == 0)

        PasteboardClient(pasteboard: pasteboard).write(ClipContent(text: "neu"))
        await monitor.poll()
        await monitor.poll()
        #expect(changes == 1)
    }

    @Test func checksLessOftenWhileIdle() {
        #expect(ClipboardMonitor.interval(idleTime: 0) < ClipboardMonitor.interval(idleTime: 60))
    }

    @Test func skipsOwnChanges() async {
        let monitor = ClipboardMonitor(pasteboard: pasteboard) { self.changes += 1 }
        PasteboardClient(pasteboard: pasteboard).write(ClipContent(text: "eigene Änderung"))
        monitor.skipCurrentContent()
        await monitor.poll()
        #expect(changes == 0)
    }
}
