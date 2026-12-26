import SwiftUI

/// Shows short confirmations at the notch. The window only exists on screen while one is visible.
final class NotchController {
    private let model = NotchModel()
    private var panel: NSPanel?
    private var hideTask: Task<Void, Never>?

    private static let displayTime = Duration.seconds(1.5)
    /// Leaves room for the spring to overshoot.
    private static let margin = 30.0

    func show(_ message: NotchMessage) {
        guard let screen = Self.preferredScreen else { return }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        hideTask?.cancel()

        let geometry = NotchGeometry(screen: screen)
        model.geometry = geometry
        model.message = message
        place(panel, on: screen, geometry: geometry)
        panel.orderFrontRegardless()

        hideTask = Task {
            // The closed shape has to be on screen once before it can grow.
            try? await Task.sleep(for: .milliseconds(20))
            guard Task.isCancelled == false else { return }
            withAnimation(Design.island) { model.isOpen = true }

            try? await Task.sleep(for: Self.displayTime)
            guard Task.isCancelled == false else { return }
            hide()
        }
    }

    private func hide() {
        withAnimation(Design.island) {
            model.isOpen = false
        } completion: { [weak self] in
            // Another message may have arrived while the shape was closing.
            guard let self, self.model.isOpen == false, self.hideTask?.isCancelled != true else { return }
            self.panel?.orderOut(nil)
            self.model.message = nil
        }
    }

    /// Prefers the display with a notch, even if another one is active.
    private static var preferredScreen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? .main
    }

    private func place(_ panel: NSPanel, on screen: NSScreen, geometry: NotchGeometry) {
        let size = geometry.openSize
        let width = size.width + Self.margin * 2
        let height = size.height + geometry.topInset + Self.margin
        panel.setFrame(
            CGRect(x: screen.frame.midX - width / 2, y: screen.frame.maxY - height, width: width, height: height),
            display: true
        )
    }

    private func makePanel() -> NSPanel {
        let panel = NotchPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true
        )
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let hostingView = NSHostingView(rootView: NotchView(model: model).ignoresSafeArea())
        hostingView.sizingOptions = []
        panel.contentView = hostingView
        return panel
    }
}
