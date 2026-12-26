import SwiftUI

/// Opens and closes the history window.
final class HistoryPanelController {
    let model: HistoryModel
    private var panel: HistoryPanel?
    /// Decides whether the history may be shown.
    var unlock: () async -> Bool = { true }
    private var isUnlocking = false
    private var openTask: Task<Void, Never>?
    private var releaseTask: Task<Void, Never>?

    /// Reopening within this time is instant, afterwards the window is built again.
    private static let releaseDelay = Duration.seconds(30)

    init(model: HistoryModel) {
        self.model = model
        model.onClose = { [weak self] in self?.close() }
    }

    func toggle() {
        if panel?.isVisible == true { close() } else { open() }
    }

    func open() {
        guard isUnlocking == false else { return }
        // Must be read first: opening the window changes the focus.
        let target = FocusTarget.current()
        openTask?.cancel()
        releaseTask?.cancel()
        openTask = Task {
            isUnlocking = true
            let isUnlocked = await unlock()
            isUnlocking = false
            guard isUnlocked, Task.isCancelled == false else { return }
            await model.prepare(for: target)
            guard Task.isCancelled == false else { return }
            let panel = self.panel ?? makePanel()
            self.panel = panel
            position(panel)
            panel.makeKeyAndOrderFront(nil)
        }
    }

    func close() {
        openTask?.cancel()
        guard let panel, panel.isVisible else { return }
        panel.orderOut(nil)
        model.release()
        scheduleRelease()
    }

    /// Frees the window and everything it cached once it is no longer needed.
    private func scheduleRelease() {
        releaseTask?.cancel()
        releaseTask = Task {
            try? await Task.sleep(for: Self.releaseDelay)
            guard Task.isCancelled == false else { return }
            panel?.contentView = nil
            panel = nil
            AppIconProvider.clearCache()
            try? await model.store.releaseMemory()
            malloc_zone_pressure_relief(nil, 0)
        }
    }

    private func makePanel() -> HistoryPanel {
        let panel = HistoryPanel()
        let keyHandler = HistoryKeyHandler(model: model)
        panel.onKeyDown = keyHandler.handle
        panel.onResignKey = { [weak self] in self?.close() }

        let hostingView = NSHostingView(rootView: HistoryView(model: model))
        hostingView.sizingOptions = []
        panel.contentView = hostingView
        panel.setContentSize(Design.panelSize)
        return panel
    }

    /// Slightly above the centre of the screen that contains the pointer.
    private func position(_ panel: NSPanel) {
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? .main else { return }
        let area = screen.visibleFrame
        panel.setFrameOrigin(CGPoint(
            x: area.midX - panel.frame.width / 2,
            y: area.minY + (area.height - panel.frame.height) * 0.58
        ))
    }
}
