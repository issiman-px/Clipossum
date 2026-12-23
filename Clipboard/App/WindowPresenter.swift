import SwiftUI

/// Creates the regular windows on demand and releases them when they close.
final class WindowPresenter: NSObject, NSWindowDelegate {
    private var windows: [String: NSWindow] = [:]

    func show(id: String, title: LocalizedStringResource, content: some View) {
        if windows[id] == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: content))
            window.identifier = NSUserInterfaceItemIdentifier(id)
            window.title = String(localized: title)
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            windows[id] = window
        }
        NSApp.activate()
        windows[id]?.makeKeyAndOrderFront(nil)
    }

    func close(id: String) {
        windows[id]?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, let id = window.identifier?.rawValue else { return }
        windows[id] = nil
    }
}
