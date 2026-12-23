import AppKit
import Carbon.HIToolbox

/// Presses ⌘V in the active app.
enum PasteCommand {
    static func send() {
        let key = KeyboardLayout.keyCode(for: "v", fallback: kVK_ANSI_V)
        let source = CGEventSource(stateID: .combinedSessionState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: isDown)
            event?.flags = .maskCommand
            event?.post(tap: .cgSessionEventTap)
        }
    }
}
