import AppKit
import ApplicationServices

/// Permission that macOS requires before an app may press ⌘V for the user.
enum AccessibilityPermission {
    static var isGranted: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt, which also adds the app to the list in System Settings.
    static func request() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }
}
