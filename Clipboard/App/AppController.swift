import AppKit
import OSLog

/// Connects recording, storage, shortcuts and windows.
final class AppController {
    let settings: AppSettings
    private(set) var isPaused = false
    /// Global shortcuts that could not be registered because another app owns them.
    private(set) var unavailableShortcuts: Set<ShortcutAction> = []

    private let store: ClipStore
    private let pasteboard = PasteboardClient()
    private let lock: HistoryLock
    private let imageText: ImageTextIndexer
    private let feedback: CopyFeedback
    private let windows = WindowPresenter()
    private let history: HistoryPanelController
    private var retentionTask: Task<Void, Never>?
    private var statusItem: StatusItemController?
    private let logger = Logger(category: "App")

    private lazy var hotKeys = HotKeyCenter { [weak self] in self?.perform($0) }
    private lazy var pasteQueue = PasteQueue { [weak self] in await self?.pasteQueued($0) ?? false }
    private lazy var monitor = ClipboardMonitor { [weak self] in await self?.recordClipboard() }

    private static let focusDelay = Duration.milliseconds(80)
    private static let pasteDuration = Duration.milliseconds(150)

    init(settings: AppSettings, store: ClipStore) {
        self.settings = settings
        self.store = store
        feedback = CopyFeedback(settings: settings)
        lock = HistoryLock(settings: settings)
        imageText = ImageTextIndexer(store: store, settings: settings)
        history = HistoryPanelController(model: HistoryModel(store: store, settings: settings))
        history.model.onChoose = { [weak self] item, action in
            Task { await self?.use(item, action: action) }
        }
        history.model.onPasteQueue = { [weak self] in self?.startQueue($0) }
        history.unlock = { [lock] in await lock.unlock() }
        pasteQueue.onActivityChange = { [weak self] in self?.updateQueueShortcut() }
    }

    func start() {
        statusItem = StatusItemController(controller: self)
        registerGlobalShortcuts()
        observeDisplaySleep()
        monitor.start()
        updateSystemIsland()
        updateImageText()
        applyRetention()
        if settings.hasCompletedOnboarding == false { showOnboarding() }
    }

    func stop() async {
        monitor.stop()
        imageText.stop()
        await feedback.end()
    }

    func updateSystemIsland() {
        Task { await feedback.update() }
    }

    // MARK: - Recording

    private func recordClipboard() async {
        let app = NSWorkspace.shared.frontmostApplication
        if let bundleID = app?.bundleIdentifier, settings.excludedApps.contains(bundleID) { return }
        guard let content = pasteboard.read() else { return }

        let source = ClipSource(bundleID: app?.bundleIdentifier, name: app?.localizedName)
        guard let draft = await ClipAnalyzer.draft(from: content, source: source) else { return }
        do {
            try await store.save(draft, limit: settings.historyLimit)
            if draft.kind == .image { updateImageText() }
            await confirm(NotchMessage(draft: draft))
        } catch {
            logger.error("Saving failed: \(error.localizedDescription)")
        }
    }

    /// Text of an encrypted history is never handed to the system.
    private func confirm(_ message: NotchMessage) async {
        await feedback.show(message, includesText: await store.isEncrypted == false)
    }

    func togglePause() {
        isPaused.toggle()
        if isPaused {
            monitor.stop()
        } else {
            // Whatever was copied during the pause stays private.
            monitor.skipCurrentContent()
            monitor.start()
        }
        statusItem?.update()
    }

    /// Nobody can copy anything while the display sleeps, so polling would only waste energy.
    private func observeDisplaySleep() {
        let center = NSWorkspace.shared.notificationCenter
        Task { [weak self] in
            for await _ in center.notifications(named: NSWorkspace.screensDidSleepNotification).map({ _ in }) {
                self?.monitor.stop()
                self?.lock.lock()
            }
        }
        Task { [weak self] in
            for await _ in center.notifications(named: NSWorkspace.screensDidWakeNotification).map({ _ in }) {
                guard let self, self.isPaused == false else { continue }
                self.monitor.start()
            }
        }
    }

    // MARK: - Using clips

    private func use(_ item: ClipItem, action: ClipAction) async {
        let shouldPaste = action != .copyOnly && history.model.willPaste
        do {
            guard let content = try await store.content(of: item.id) else { return }
            pasteboard.write(content, plainText: action == .plainText)
            monitor.skipCurrentContent()
            history.close()
            try await store.markUsed(item.id)
        } catch {
            logger.error("Using a clip failed: \(error.localizedDescription)")
            return
        }

        if shouldPaste {
            // Gives the previous window time to become key again.
            try? await Task.sleep(for: Self.focusDelay)
            PasteCommand.send()
        } else {
            await confirm(NotchMessage(item: item))
        }
    }

    // MARK: - Pasting several clips

    var queuedCount: Int { pasteQueue.items.count }

    func discardQueue() { pasteQueue.clear() }

    /// Pastes the first clip right away if possible. The shortcut pastes the others.
    private func startQueue(_ items: [ClipItem]) {
        let shouldPaste = history.model.willPaste
        history.close()
        pasteQueue.start(with: items)
        Task {
            if shouldPaste {
                try? await Task.sleep(for: Self.focusDelay)
                pasteQueue.pasteNext()
            } else {
                await announceNextQueued()
            }
        }
    }

    private func pasteQueued(_ item: ClipItem) async -> Bool {
        guard let content = try? await store.content(of: item.id) else { return false }
        pasteboard.write(content)
        monitor.skipCurrentContent()
        try? await store.markUsed(item.id)
        if AccessibilityPermission.isGranted {
            PasteCommand.send()
            // The app has to read the pasteboard before the next clip may replace this one.
            try? await Task.sleep(for: Self.pasteDuration)
        }
        await announceNextQueued()
        return true
    }

    private func announceNextQueued() async {
        guard let next = pasteQueue.items.first else { return }
        await confirm(NotchMessage(item: next, isNext: true))
    }

    /// The shortcut stays available to other apps while nothing is queued.
    private func updateQueueShortcut() {
        guard pasteQueue.items.isEmpty == false, let shortcut = settings.shortcuts[.pasteNext] else {
            return hotKeys.unregister(.pasteNext)
        }
        _ = hotKeys.register(shortcut, for: .pasteNext)
    }

    // MARK: - History

    var isHistoryEncrypted: Bool {
        get async { await store.isEncrypted }
    }

    func setHistoryEncrypted(_ isEncrypted: Bool) async throws {
        try await store.setEncrypted(isEncrypted)
    }

    var hasRecoveryCode: Bool {
        get async { await store.hasRecoveryCode }
    }

    /// Returns `nil` if the user does not confirm.
    func createRecoveryCode() async throws -> RecoveryCode? {
        guard await lock.unlock() else { return nil }
        return try await store.createRecoveryCode()
    }

    func copyConfidentially(_ text: String) {
        pasteboard.writeConfidential(text)
        monitor.skipCurrentContent()
    }

    func setRequiresAuthentication(_ isRequired: Bool) async {
        await lock.setRequired(isRequired)
    }

    func updateImageText() { imageText.update() }

    /// Deletes old clips now and then every hour, but only while a period is set.
    func applyRetention() {
        retentionTask?.cancel()
        let days = settings.retentionDays
        guard days > 0 else { return }
        retentionTask = Task {
            while Task.isCancelled == false {
                do {
                    try await store.deleteUnused(since: .now.addingTimeInterval(-Double(days) * 24 * 60 * 60))
                } catch {
                    logger.error("Deleting old clips failed: \(error.localizedDescription)")
                }
                try? await Task.sleep(for: .seconds(60 * 60), tolerance: .seconds(10 * 60))
            }
        }
    }

    func clearHistory() {
        Task {
            do { try await store.deleteUnpinned() } catch {
                logger.error("Clearing failed: \(error.localizedDescription)")
            }
        }
    }

    func applyHistoryLimit() {
        let limit = settings.historyLimit
        Task {
            do { try await store.trim(to: limit) } catch {
                logger.error("Trimming failed: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Shortcuts

    func registerGlobalShortcuts() {
        hotKeys.unregisterAll()
        unavailableShortcuts = []
        for action in ShortcutAction.allCases where action.isGlobal {
            guard let shortcut = settings.shortcuts[action] else { continue }
            if hotKeys.register(shortcut, for: action) == false { unavailableShortcuts.insert(action) }
        }
        updateQueueShortcut()
    }

    func suspendGlobalShortcuts() {
        hotKeys.unregisterAll()
    }

    func resetShortcuts() {
        settings.resetShortcuts()
        registerGlobalShortcuts()
    }

    private func perform(_ action: ShortcutAction) {
        switch action {
        case .openHistory: toggleHistory()
        case .togglePause: togglePause()
        case .pasteNext: pasteQueue.pasteNext()
        case .copyOnly, .pastePlainText, .addToQueue, .togglePin, .deleteItem: break
        }
    }

    // MARK: - Windows

    func toggleHistory() { history.toggle() }

    func showSettings() {
        history.close()
        windows.show(id: "settings", title: "Settings", content: SettingsView(controller: self))
    }

    private func showOnboarding() {
        let view = OnboardingView(settings: settings, controller: self) { [weak self] in
            self?.settings.hasCompletedOnboarding = true
            self?.windows.close(id: "onboarding")
        }
        windows.show(id: "onboarding", title: "Set Up Clipboard", content: view)
    }
}
