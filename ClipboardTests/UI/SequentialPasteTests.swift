import AppKit
import Carbon.HIToolbox
import Testing
@testable import Clipboard

/// Fills a form the way a user does: mark clips with the keyboard, press Return, then paste field by field.
final class SequentialPasteTests {
    private let suite = "tests-\(UUID().uuidString)"
    private let pasteboard = NSPasteboard.withUniqueName()
    private let store: ClipStore
    private let model: HistoryModel

    init() async throws {
        store = try ClipStore(url: nil)
        model = HistoryModel(
            store: store, settings: AppSettings(defaults: try #require(UserDefaults(suiteName: suite)))
        )
        for text in ["Berlin", "10115", "Ada Lovelace"] { try await store.save(.sample(text), limit: 100) }
        await model.prepare(for: .none)
    }

    isolated deinit {
        pasteboard.releaseGlobally()
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func press(_ key: Int, _ modifiers: NSEvent.ModifierFlags = [], characters: String = "") throws {
        let event = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: UInt16(key)
        ))
        #expect(HistoryKeyHandler(model: model).handle(event))
    }

    @Test func fillsFormFieldByField() async throws {
        var fields = (1...3).map { _ in NSTextView(frame: CGRect(x: 0, y: 0, width: 200, height: 20)) }[...]
        let form = Array(fields)
        let queue = PasteQueue { [store, pasteboard] item in
            guard let content = try? await store.content(of: item.id) else { return false }
            PasteboardClient(pasteboard: pasteboard).write(content)
            return fields.removeFirst().readSelection(from: pasteboard)
        }
        model.onPasteQueue = queue.start

        try press(kVK_ANSI_E, .command, characters: "e")
        try press(kVK_DownArrow)
        try press(kVK_ANSI_E, .command, characters: "e")
        try press(kVK_DownArrow)
        try press(kVK_ANSI_E, .command, characters: "e")
        try press(kVK_Return)

        // Three quick presses without waiting in between.
        queue.pasteNext()
        queue.pasteNext()
        await queue.pasteNext().value
        #expect(form.map(\.string) == ["Ada Lovelace", "10115", "Berlin"])
    }

    @Test func escapeDiscardsMarksBeforeClosing() throws {
        var isClosed = false
        model.onClose = { isClosed = true }
        try press(kVK_ANSI_E, .command, characters: "e")
        try press(kVK_Escape)
        #expect(model.queue.isEmpty)
        #expect(isClosed == false)
        try press(kVK_Escape)
        #expect(isClosed)
    }
}
