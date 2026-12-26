import AppKit

/// AppKit normally moves windows below the menu bar. This one has to stay at the very top.
final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}
