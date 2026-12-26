import AppKit

/// Since macOS 15.4 users can decide per app whether it may read the pasteboard.
enum PasteboardPermission {
    static var isDenied: Bool { NSPasteboard.general.accessBehavior == .alwaysDeny }
    static var isUnrestricted: Bool { NSPasteboard.general.accessBehavior == .alwaysAllow }

    static func openSystemSettings() {
        let address = "x-apple.systempreferences:com.apple.preference.security?Privacy_Pasteboard"
        guard let url = URL(string: address) else { return }
        NSWorkspace.shared.open(url)
    }
}
