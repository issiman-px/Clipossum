import SwiftUI

/// Shows what Return will do right now, plus the current shortcuts.
struct HistoryFooter: View {
    let model: HistoryModel

    var body: some View {
        HStack(spacing: Design.padding) {
            if let errorMessage = model.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            } else {
                ShortcutHint(keys: "↩", title: primaryTitle)
                    .foregroundStyle(.primary)
            }
            Spacer(minLength: 0)
            if model.canUndoDelete {
                ShortcutHint(keys: "⌘Z", title: "Restore")
            }
            if let shortcut = model.settings.shortcuts[.pastePlainText] {
                ShortcutHint(keys: shortcut.displayText, title: "Text Only")
            }
            if let shortcut = model.settings.shortcuts[.addToQueue] {
                ShortcutHint(keys: shortcut.displayText, title: "Queue")
            }
            if model.canUndoDelete == false, let shortcut = model.settings.shortcuts[.filterByApp] {
                ShortcutHint(keys: shortcut.displayText, title: model.appID == nil ? "This App" : "All Apps")
            }
            if let shortcut = model.settings.shortcuts[.togglePin] {
                ShortcutHint(keys: shortcut.displayText, title: "Pin")
            }
            if let shortcut = model.settings.shortcuts[.deleteItem] {
                ShortcutHint(keys: shortcut.displayText, title: "Delete")
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .padding(.horizontal, Design.padding + 4)
        .padding(.vertical, 11)
    }

    private var primaryTitle: LocalizedStringResource {
        if model.queue.isEmpty == false { return "Paste \(model.queue.count) in Order" }
        guard model.willPaste else { return "Copy" }
        guard let appName = model.target.appName else { return "Paste" }
        return "Paste into \(appName)"
    }
}
