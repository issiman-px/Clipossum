import AppKit

/// The standard commands. Without them ⌘C, ⌘V or ⌘W would not work inside the app's own windows.
enum MainMenu {
    static func make(settingsTarget: AnyObject, settingsAction: Selector) -> NSMenu {
        let settings = NSMenuItem(title: String(localized: "Settings …"), action: settingsAction, keyEquivalent: ",")
        settings.target = settingsTarget

        let menu = NSMenu()
        menu.addItem(submenu("Clipossum", items: [
            item("About Clipossum", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            .separator(),
            settings,
            .separator(),
            item("Hide Clipossum", #selector(NSApplication.hide), "h"),
            item("Quit Clipossum", #selector(NSApplication.terminate), "q")
        ]))
        menu.addItem(submenu("Edit", items: [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "Z"),
            .separator(),
            item("Cut", #selector(NSText.cut), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste), "v"),
            item("Select All", #selector(NSText.selectAll), "a")
        ]))
        menu.addItem(submenu("Window", items: [
            item("Close", #selector(NSWindow.performClose), "w"),
            item("Minimize", #selector(NSWindow.performMiniaturize), "m")
        ]))
        return menu
    }

    private static func item(_ title: LocalizedStringResource, _ action: Selector, _ key: String) -> NSMenuItem {
        NSMenuItem(title: String(localized: title), action: action, keyEquivalent: key)
    }

    private static func submenu(_ title: LocalizedStringResource, items: [NSMenuItem]) -> NSMenuItem {
        let menu = NSMenu(title: String(localized: title))
        menu.items = items
        let item = NSMenuItem()
        item.submenu = menu
        return item
    }
}
