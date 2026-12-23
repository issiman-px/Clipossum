import AppKit
import Carbon.HIToolbox
import Testing
@testable import Clipboard

final class AppSettingsTests {
    private let suite = "tests-\(UUID().uuidString)"
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suite))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    @Test func startsWithDefaults() {
        let settings = AppSettings(defaults: defaults)
        #expect(settings.historyLimit == 1000)
        #expect(settings.shortcuts[.openHistory] == Shortcut(keyCode: kVK_ANSI_C, modifiers: [.command, .shift]))
    }

    @Test func changedAndRemovedShortcutsPersist() {
        let shortcut = Shortcut(keyCode: kVK_ANSI_V, modifiers: [.command, .option])
        let settings = AppSettings(defaults: defaults)
        settings.setShortcut(shortcut, for: .openHistory)
        settings.setShortcut(nil, for: .togglePin)

        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.shortcuts[.openHistory] == shortcut)
        #expect(reloaded.shortcuts[.togglePin] == nil)
    }

    @Test func actionsOfAnUpdateGetTheirDefaultShortcut() {
        let settings = AppSettings(defaults: defaults)
        settings.setShortcut(nil, for: .togglePin)
        // As saved by a version that did not know the queue yet.
        defaults.set(["openHistory", "togglePin"], forKey: "knownShortcutActions")
        settings.setShortcut(nil, for: .addToQueue)
        defaults.set(["openHistory", "togglePin"], forKey: "knownShortcutActions")

        let updated = AppSettings(defaults: defaults)
        #expect(updated.shortcuts[.addToQueue] == ShortcutAction.addToQueue.defaultShortcut)
        #expect(updated.shortcuts[.togglePin] == nil)
    }

    @Test func findsConflictingAction() throws {
        let settings = AppSettings(defaults: defaults)
        let taken = try #require(settings.shortcuts[.togglePin])
        #expect(settings.conflict(for: taken, excluding: .copyOnly) == .togglePin)
        #expect(settings.conflict(for: taken, excluding: .togglePin) == nil)
    }

    @Test func shortcutIgnoresIrrelevantModifiers() {
        let plain = Shortcut(keyCode: kVK_DownArrow, modifiers: [])
        #expect(Shortcut(keyCode: kVK_DownArrow, modifiers: [.function, .numericPad, .capsLock]) == plain)
    }
}
