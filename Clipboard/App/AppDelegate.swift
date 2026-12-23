import AppKit

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AppController?

    static func main() {
        if CommandLine.arguments.contains(TextRecognizer.helperArgument) { return TextRecognizer.runAsHelper() }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        // The application only keeps a weak reference to its delegate.
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests use the app as host, but must not touch the real history.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        guard isOnlyInstance else { return NSApp.terminate(nil) }

        NSApp.mainMenu = MainMenu.make(settingsTarget: self, settingsAction: #selector(openSettings))
        guard let store = openStore() else { return NSApp.terminate(nil) }
        let controller = AppController(settings: AppSettings(), store: store)
        self.controller = controller
        controller.start()
    }

    /// Opening the app again while it is running shows the history.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if hasVisibleWindows == false { controller?.toggleHistory() }
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        controller?.updateSystemIsland()
    }

    /// Removes the app from the Dynamic Island before it quits.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let controller else { return .terminateNow }
        Task {
            await controller.stop()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    @objc private func openSettings() {
        controller?.showSettings()
    }

    /// Two running copies would record everything twice. The one that started first stays.
    /// Launch with `-allowsMultipleInstances YES` to test a build next to the installed app.
    private var isOnlyInstance: Bool {
        guard UserDefaults.standard.bool(forKey: "allowsMultipleInstances") == false,
              let bundleID = Bundle.main.bundleIdentifier else { return true }
        let current = NSRunningApplication.current
        let ownLaunch = current.launchDate ?? .now
        return NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).allSatisfy {
            $0 == current || ($0.launchDate ?? .distantPast) > ownLaunch
        }
    }

    /// Falls back to a temporary history, but only if the user agrees.
    private func openStore() -> ClipStore? {
        let url = URL.applicationSupportDirectory.appending(path: "Clipboard/History.sqlite")
        do {
            return try openStore(at: url)
        } catch {
            let alert = NSAlert(error: error)
            alert.informativeText = String(
                localized: "Continue without the saved history? New clips are then lost when you quit."
            )
            alert.addButton(withTitle: String(localized: "Continue"))
            alert.addButton(withTitle: String(localized: "Quit"))
            NSApp.activate()
            guard alert.runModal() == .alertFirstButtonReturn else { return nil }
            return try? ClipStore(url: nil)
        }
    }

    private func openStore(at url: URL) throws -> ClipStore {
        do {
            return try ClipStore(url: url)
        } catch KeyVault.VaultError.unusableKey(hasRecoveryCode: true) {
            guard RecoveryPrompt.recover(KeyVault(historyURL: url)) else {
                throw KeyVault.VaultError.unusableKey(hasRecoveryCode: true)
            }
            return try ClipStore(url: url)
        }
    }
}
