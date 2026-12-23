import Carbon.HIToolbox
import SwiftUI

/// Button that records the next key combination.
struct ShortcutRecorder: View {
    let action: ShortcutAction
    let controller: AppController

    @State private var isRecording = false
    @State private var monitor: Any?
    @State private var message: String?

    private var shortcut: Shortcut? { controller.settings.shortcuts[action] }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Button(title, action: toggleRecording)
                    .monospacedDigit()
                    .accessibilityLabel("Shortcut for \(action.title)")
                    .accessibilityValue(title)
                if shortcut != nil, isRecording == false {
                    Button("Remove Shortcut", systemImage: "xmark.circle.fill", action: clear)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.plain)
                        .foregroundStyle(.tertiary)
                }
            }
            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .onDisappear(perform: stopRecording)
    }

    private var title: String {
        if isRecording { String(localized: "Press Keys …") } else { shortcut?.displayText ?? String(localized: "Set") }
    }

    private func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    private func startRecording() {
        message = nil
        isRecording = true
        // Otherwise pressing the current shortcut would open the history instead.
        controller.suspendGlobalShortcuts()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            record(event)
            return nil
        }
    }

    private func stopRecording() {
        guard isRecording else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
        controller.registerGlobalShortcuts()
    }

    private func record(_ event: NSEvent) {
        let newShortcut = Shortcut(event: event)
        if Int(event.keyCode) == kVK_Escape, newShortcut.hasPrimaryModifier == false {
            stopRecording()
            return
        }
        guard newShortcut.hasPrimaryModifier else {
            message = String(localized: "Please combine with ⌘, ⌥ or ⌃.")
            return
        }
        if let other = controller.settings.conflict(for: newShortcut, excluding: action) {
            message = String(localized: "Already used: \(other.title)")
            return
        }

        let previous = shortcut
        controller.settings.setShortcut(newShortcut, for: action)
        stopRecording()
        if action.isGlobal, controller.unavailableShortcuts.contains(action) {
            controller.settings.setShortcut(previous, for: action)
            controller.registerGlobalShortcuts()
            message = String(localized: "Another app uses this shortcut.")
        } else {
            message = nil
        }
    }

    private func clear() {
        message = nil
        controller.settings.setShortcut(nil, for: action)
        controller.registerGlobalShortcuts()
    }
}
