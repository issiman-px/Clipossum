import AppKit

/// Floating window that takes keyboard input without deactivating the current app.
final class HistoryPanel: NSPanel {
    var onKeyDown: (NSEvent) -> Bool = { _ in false }
    var onResignKey: () -> Void = {}

    init() {
        super.init(
            contentRect: CGRect(origin: .zero, size: Design.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        title = String(localized: "Clipboard History")
        level = .floating
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .utilityWindow
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    }

    override var canBecomeKey: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, isComposingText == false, onKeyDown(event) { return }
        super.sendEvent(event)
    }

    /// Shortcuts with ⌘ arrive here before they would reach `sendEvent`.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, isComposingText == false, onKeyDown(event) { return true }
        return super.performKeyEquivalent(with: event)
    }

    override func resignKey() {
        super.resignKey()
        onResignKey()
    }

    /// While an input method composes a character, arrows and Return belong to it.
    private var isComposingText: Bool {
        (firstResponder as? NSTextView)?.hasMarkedText() ?? false
    }
}
