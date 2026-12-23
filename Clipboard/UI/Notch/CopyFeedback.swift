import AppKit

/// Confirms copies in the system's Dynamic Island where possible and draws the confirmation otherwise.
final class CopyFeedback {
    private let settings: AppSettings
    private let notch = NotchController()
    /// Holds a `SystemIsland`. Stored properties cannot be limited to newer systems.
    private var island: AnyObject?

    init(settings: AppSettings) {
        self.settings = settings
    }

    /// Whether this Mac has a Dynamic Island that apps can use.
    static var supportsSystemIsland: Bool {
        guard #available(macOS 27.3, *) else { return false }
        return NSScreen.screens.contains { NotchGeometry(screen: $0).style == .dynamicIsland }
    }

    func show(_ message: NotchMessage, includesText: Bool) async {
        guard settings.showsNotchFeedback else { return }
        if #available(macOS 27.3, *), usesSystemIsland,
           await systemIsland.show(message, includesText: includesText) { return }
        notch.show(message)
    }

    /// Starts or ends the activity. Best called while the app is in the foreground.
    func update() async {
        guard #available(macOS 27.3, *) else { return }
        if usesSystemIsland {
            systemIsland.prepare()
        } else {
            await end()
        }
    }

    func end() async {
        guard #available(macOS 27.3, *), let island = island as? SystemIsland else { return }
        await island.end()
    }

    private var usesSystemIsland: Bool {
        settings.showsNotchFeedback && settings.usesSystemIsland && Self.supportsSystemIsland
    }

    @available(macOS 27.3, *)
    private var systemIsland: SystemIsland {
        if let island = island as? SystemIsland { return island }
        let island = SystemIsland()
        self.island = island
        return island
    }
}
