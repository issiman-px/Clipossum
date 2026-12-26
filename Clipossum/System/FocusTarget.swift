import AppKit
import ApplicationServices

/// The app and control that had keyboard focus before the history was opened.
struct FocusTarget {
    enum Field {
        case editable, notEditable
        /// The app does not say. Common for web content in browsers.
        case unknown
    }

    let processID: pid_t?
    let appName: String?
    let field: Field

    static let none = FocusTarget(processID: nil, appName: nil, field: .notEditable)

    /// Pasting into an unknown field is harmless, because apps ignore ⌘V where it makes no sense.
    var acceptsPaste: Bool { processID != nil && field != .notEditable }

    static func current() -> FocusTarget {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return .none }
        return FocusTarget(
            processID: app.processIdentifier,
            appName: app.localizedName,
            field: AccessibilityPermission.isGranted ? focusedField(in: app.processIdentifier) : .notEditable
        )
    }

    private static func focusedField(in processID: pid_t) -> Field {
        let app = AXUIElementCreateApplication(processID)
        // An unresponsive app must not delay opening the history.
        AXUIElementSetMessagingTimeout(app, 0.15)

        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return .unknown }
        let element = unsafeDowncast(value, to: AXUIElement.self)
        AXUIElementSetMessagingTimeout(element, 0.15)

        let editableRoles = [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole]
        let vagueRoles = ["AXWebArea", kAXWindowRole, kAXGroupRole, kAXApplicationRole, kAXUnknownRole]
        guard let role = attribute(kAXRoleAttribute, of: element) else { return .unknown }
        if editableRoles.contains(role) { return .editable }

        var isSettable: DarwinBoolean = false
        let status = AXUIElementIsAttributeSettable(element, kAXSelectedTextRangeAttribute as CFString, &isSettable)
        if status == .success, isSettable.boolValue { return .editable }
        return vagueRoles.contains(role) ? .unknown : .notEditable
    }

    private static func attribute(_ name: String, of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? String
    }
}
