import AppKit
import Carbon.HIToolbox

/// Every action whose shortcut can be changed. Raw values are persisted.
nonisolated enum ShortcutAction: String, CaseIterable, Identifiable, Sendable {
    case openHistory, togglePause, pasteNext
    case copyOnly, pastePlainText, addToQueue, filterByApp, togglePin, deleteItem

    var id: Self { self }

    /// Global shortcuts work in every app, the others only while the history is open.
    var isGlobal: Bool {
        switch self {
        case .openHistory, .togglePause, .pasteNext: true
        case .copyOnly, .pastePlainText, .addToQueue, .filterByApp, .togglePin, .deleteItem: false
        }
    }

    var title: String {
        switch self {
        case .openHistory: String(localized: "Open History")
        case .togglePause: String(localized: "Pause Recording")
        case .pasteNext: String(localized: "Paste Next in Queue")
        case .copyOnly: String(localized: "Copy Only")
        case .pastePlainText: String(localized: "Paste as Plain Text")
        case .addToQueue: String(localized: "Add to Queue")
        case .filterByApp: String(localized: "Only This App")
        case .togglePin: String(localized: "Pin or Unpin")
        case .deleteItem: String(localized: "Delete Clip")
        }
    }

    var defaultShortcut: Shortcut? {
        switch self {
        case .openHistory: Shortcut(keyCode: kVK_ANSI_C, modifiers: [.command, .shift])
        case .togglePause: nil
        case .pasteNext: Shortcut(keyCode: kVK_ANSI_V, modifiers: [.command, .control])
        case .copyOnly: Shortcut(keyCode: kVK_Return, modifiers: .command)
        case .pastePlainText: Shortcut(keyCode: kVK_Return, modifiers: .option)
        case .addToQueue: Shortcut(keyCode: kVK_ANSI_E, modifiers: .command)
        case .filterByApp: Shortcut(keyCode: kVK_ANSI_F, modifiers: .command)
        case .togglePin: Shortcut(keyCode: kVK_ANSI_P, modifiers: .command)
        case .deleteItem: Shortcut(keyCode: kVK_Delete, modifiers: .command)
        }
    }

    static var defaults: [ShortcutAction: Shortcut] {
        allCases.reduce(into: [:]) { $0[$1] = $1.defaultShortcut }
    }
}
