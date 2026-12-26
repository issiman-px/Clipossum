import AppKit

/// Menu bar icon: click opens the history, right-click opens the menu.
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private unowned let controller: AppController

    init(controller: AppController) {
        self.controller = controller
        super.init()
        statusItem.button?.target = self
        statusItem.button?.action = #selector(handleClick)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        update()
    }

    func update() {
        let name = controller.isPaused ? "pause.circle" : "list.clipboard"
        let label = controller.isPaused ? String(localized: "Clipossum, paused") : "Clipossum"
        statusItem.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: label)
    }

    @objc private func handleClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            controller.toggleHistory()
        }
    }

    private func showMenu() {
        // Assigned only for this click, otherwise a left click would open the menu as well.
        statusItem.menu = makeMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(makeItem("Open History", symbol: "list.clipboard", action: #selector(openHistory)))
        menu.addItem(controller.isPaused
            ? makeItem("Resume Recording", symbol: "play", action: #selector(togglePause))
            : makeItem("Pause Recording", symbol: "pause", action: #selector(togglePause)))
        if controller.queuedCount > 0 {
            menu.addItem(makeItem(
                "Discard Queue (\(controller.queuedCount))", symbol: "xmark.circle", action: #selector(discardQueue)
            ))
        }
        menu.addItem(.separator())
        menu.addItem(makeItem("Settings …", symbol: "gearshape", action: #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(withTitle: String(localized: "Quit Clipossum"), action: #selector(NSApplication.terminate), keyEquivalent: "q")
        return menu
    }

    private func makeItem(_ title: LocalizedStringResource, symbol: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: String(localized: title), action: action, keyEquivalent: key)
        item.target = self
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        return item
    }

    @objc private func openHistory() { controller.toggleHistory() }
    @objc private func togglePause() { controller.togglePause() }
    @objc private func discardQueue() { controller.discardQueue() }
    @objc private func openSettings() { controller.showSettings() }
}
