import AppKit
import Carbon.HIToolbox

/// Maps key presses in the history window to actions. Returns `true` if a key was used.
struct HistoryKeyHandler {
    let model: HistoryModel

    func handle(_ event: NSEvent) -> Bool {
        let shortcut = Shortcut(event: event)
        if let action = model.settings.shortcuts.first(where: { entry in
            entry.key.isGlobal == false && entry.value == shortcut
        })?.key {
            perform(action)
            return true
        }
        return handleFixedKey(shortcut, characters: event.charactersIgnoringModifiers)
    }

    private func perform(_ action: ShortcutAction) {
        switch action {
        case .copyOnly: model.chooseSelected(.copyOnly)
        case .pastePlainText: model.chooseSelected(.plainText)
        case .addToQueue:
            guard let item = model.selectedItem else { return }
            model.toggleQueued(item)
        case .filterByApp: model.toggleAppFilter()
        case .togglePin:
            guard let item = model.selectedItem else { return }
            Task { await model.togglePin(item) }
        case .deleteItem:
            guard let item = model.selectedItem else { return }
            Task { await model.delete(item) }
        case .openHistory, .togglePause, .pasteNext: break
        }
    }

    private func handleFixedKey(_ shortcut: Shortcut, characters: String?) -> Bool {
        let modifiers = shortcut.modifiers

        switch (Int(shortcut.keyCode), modifiers) {
        case (kVK_DownArrow, []): model.moveSelection(by: 1)
        case (kVK_UpArrow, []): model.moveSelection(by: -1)
        case (kVK_PageDown, _): model.moveSelection(by: 7)
        case (kVK_PageUp, _): model.moveSelection(by: -7)
        case (kVK_DownArrow, .command): model.selectLast()
        case (kVK_UpArrow, .command): model.selectFirst()
        case (kVK_Return, []), (kVK_ANSI_KeypadEnter, _): model.confirm()
        case (kVK_Tab, []): model.filter = model.filter.advanced(by: 1)
        case (kVK_Tab, .shift): model.filter = model.filter.advanced(by: -1)
        case (kVK_Escape, _):
            goBack()
        default: return handleCommand(modifiers, characters: characters)
        }
        return true
    }

    /// Escape undoes one step at a time before it closes the window.
    private func goBack() {
        if model.query.isEmpty == false {
            model.query = ""
        } else if model.appID != nil {
            model.appID = nil
        } else if model.queue.isEmpty == false {
            model.clearQueue()
        } else {
            model.onClose()
        }
    }

    private func handleCommand(_ modifiers: NSEvent.ModifierFlags, characters: String?) -> Bool {
        guard modifiers == .command, let characters else { return false }
        if let digit = Int(characters), (1...9).contains(digit) {
            model.choose(at: digit - 1)
            return true
        }
        if characters == "z", model.canUndoDelete {
            Task { await model.undoDelete() }
            return true
        }
        return false
    }
}
