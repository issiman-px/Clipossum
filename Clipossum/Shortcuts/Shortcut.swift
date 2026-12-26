import AppKit
import Carbon.HIToolbox

/// A key combination, stored independently of the keyboard layout.
nonisolated struct Shortcut: Codable, Hashable, Sendable {
    let keyCode: UInt16
    let modifierFlags: UInt

    private static let relevantModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    init(keyCode: Int, modifiers: NSEvent.ModifierFlags) {
        self.keyCode = UInt16(keyCode)
        modifierFlags = modifiers.intersection(Self.relevantModifiers).rawValue
    }

    @MainActor
    init(event: NSEvent) {
        self.init(keyCode: Int(event.keyCode), modifiers: event.modifierFlags)
    }

    var modifiers: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifierFlags) }

    /// Without one of these modifiers a shortcut would block normal typing.
    var hasPrimaryModifier: Bool {
        modifiers.isDisjoint(with: [.command, .option, .control]) == false
    }

    var carbonModifiers: UInt32 {
        var result = 0
        if modifiers.contains(.command) { result |= cmdKey }
        if modifiers.contains(.option) { result |= optionKey }
        if modifiers.contains(.control) { result |= controlKey }
        if modifiers.contains(.shift) { result |= shiftKey }
        return UInt32(result)
    }

    @MainActor
    var displayText: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        return result + KeyboardLayout.label(for: keyCode)
    }
}
