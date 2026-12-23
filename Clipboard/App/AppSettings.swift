import Foundation
import Observation

/// User preferences, written through to `UserDefaults`.
@Observable
final class AppSettings {
    private enum Key {
        static let historyLimit = "historyLimit"
        static let pastesAutomatically = "pastesAutomatically"
        static let showsNotchFeedback = "showsNotchFeedback"
        static let usesSystemIsland = "usesSystemIsland"
        static let recognizesImageText = "recognizesImageText"
        static let requiresAuthentication = "requiresAuthentication"
        static let retentionDays = "retentionDays"
        static let excludedApps = "excludedApps"
        static let shortcuts = "shortcuts"
        static let knownShortcutActions = "knownShortcutActions"
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
    }

    static let historyLimits = [100, 500, 1000, 5000]
    /// Zero keeps clips without a time limit.
    static let retentionPeriods = [0, 1, 7, 30, 90]

    var historyLimit: Int { didSet { defaults.set(historyLimit, forKey: Key.historyLimit) } }
    var pastesAutomatically: Bool {
        didSet { defaults.set(pastesAutomatically, forKey: Key.pastesAutomatically) }
    }
    var showsNotchFeedback: Bool {
        didSet { defaults.set(showsNotchFeedback, forKey: Key.showsNotchFeedback) }
    }
    /// Uses the system's Dynamic Island instead of the drawn confirmation, where available.
    var usesSystemIsland: Bool {
        didSet { defaults.set(usesSystemIsland, forKey: Key.usesSystemIsland) }
    }
    /// Makes images searchable by the text they contain.
    var recognizesImageText: Bool {
        didSet { defaults.set(recognizesImageText, forKey: Key.recognizesImageText) }
    }
    /// Change only through `HistoryLock`, which asks for permission first.
    var requiresAuthentication: Bool {
        didSet { defaults.set(requiresAuthentication, forKey: Key.requiresAuthentication) }
    }
    var retentionDays: Int { didSet { defaults.set(retentionDays, forKey: Key.retentionDays) } }
    var excludedApps: [String] { didSet { defaults.set(excludedApps, forKey: Key.excludedApps) } }
    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Key.hasCompletedOnboarding) }
    }
    private(set) var shortcuts: [ShortcutAction: Shortcut]

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.historyLimit: 1000,
            Key.pastesAutomatically: true,
            Key.showsNotchFeedback: true,
            Key.usesSystemIsland: true,
            Key.recognizesImageText: true,
            Key.excludedApps: ["com.apple.Passwords", "com.apple.keychainaccess"]
        ])
        historyLimit = defaults.integer(forKey: Key.historyLimit)
        pastesAutomatically = defaults.bool(forKey: Key.pastesAutomatically)
        showsNotchFeedback = defaults.bool(forKey: Key.showsNotchFeedback)
        usesSystemIsland = defaults.bool(forKey: Key.usesSystemIsland)
        recognizesImageText = defaults.bool(forKey: Key.recognizesImageText)
        requiresAuthentication = defaults.bool(forKey: Key.requiresAuthentication)
        retentionDays = defaults.integer(forKey: Key.retentionDays)
        excludedApps = defaults.stringArray(forKey: Key.excludedApps) ?? []
        hasCompletedOnboarding = defaults.bool(forKey: Key.hasCompletedOnboarding)
        shortcuts = Self.loadShortcuts(from: defaults)
    }

    /// The action that already uses `shortcut`, if any.
    func conflict(for shortcut: Shortcut, excluding action: ShortcutAction) -> ShortcutAction? {
        shortcuts.first { $0.key != action && $0.value == shortcut }?.key
    }

    func setShortcut(_ shortcut: Shortcut?, for action: ShortcutAction) {
        shortcuts[action] = shortcut
        saveShortcuts()
    }

    func resetShortcuts() {
        shortcuts = ShortcutAction.defaults
        saveShortcuts()
    }

    private func saveShortcuts() {
        let stored = Dictionary(uniqueKeysWithValues: shortcuts.map { ($0.key.rawValue, $0.value) })
        defaults.set(try? JSONEncoder().encode(stored), forKey: Key.shortcuts)
        defaults.set(ShortcutAction.allCases.map(\.rawValue), forKey: Key.knownShortcutActions)
    }

    private static func loadShortcuts(from defaults: UserDefaults) -> [ShortcutAction: Shortcut] {
        guard let data = defaults.data(forKey: Key.shortcuts),
              let stored = try? JSONDecoder().decode([String: Shortcut].self, from: data) else {
            return ShortcutAction.defaults
        }
        var shortcuts = stored.reduce(into: [ShortcutAction: Shortcut]()) { result, entry in
            guard let action = ShortcutAction(rawValue: entry.key) else { return }
            result[action] = entry.value
        }
        // Actions added by an update get their default. Shortcuts the user removed stay removed.
        let known = defaults.stringArray(forKey: Key.knownShortcutActions) ?? Array(stored.keys)
        for action in ShortcutAction.allCases where known.contains(action.rawValue) == false {
            guard let shortcut = action.defaultShortcut, shortcuts.values.contains(shortcut) == false else { continue }
            shortcuts[action] = shortcut
        }
        return shortcuts
    }
}
