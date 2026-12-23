import Carbon.HIToolbox
import Testing
@testable import Clipboard

struct HotKeyCenterTests {
    private final class Log { var actions: [ShortcutAction] = [] }

    /// Delivers the same event that the system sends for a registered shortcut.
    private func press(_ action: ShortcutAction) throws {
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        let index = try #require(ShortcutAction.allCases.firstIndex(of: action))
        var id = EventHotKeyID(signature: 0x434C4950, id: UInt32(index))
        SetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            MemoryLayout<EventHotKeyID>.size, &id
        )
        SendEventToEventTarget(event, GetApplicationEventTarget())
    }

    @Test func reportsPressedAction() throws {
        let log = Log()
        let center = HotKeyCenter { log.actions.append($0) }
        try press(.pasteNext)
        try press(.openHistory)
        #expect(log.actions == [.pasteNext, .openHistory])
        withExtendedLifetime(center) {}
    }

    @Test func shortcutCanBeReleasedAndTakenAgain() {
        let center = HotKeyCenter { _ in }
        let shortcut = Shortcut(keyCode: kVK_F18, modifiers: [.command, .control, .option])
        for _ in 1...2 {
            #expect(center.register(shortcut, for: .pasteNext))
            center.unregister(.pasteNext)
        }
    }
}
