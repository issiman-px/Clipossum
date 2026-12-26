import Foundation
import LocalAuthentication

/// Optionally asks for Touch ID, Apple Watch or the password before the history is shown.
final class HistoryLock {
    private let settings: AppSettings
    private let authenticate: (String) async -> Bool
    private let now: () -> ContinuousClock.Instant
    private var lastUse: ContinuousClock.Instant?

    /// Within this time after the last use, the history opens without asking again.
    static let gracePeriod = Duration.seconds(5 * 60)

    init(
        settings: AppSettings,
        authenticate: @escaping (String) async -> Bool = HistoryLock.askSystem,
        now: @escaping () -> ContinuousClock.Instant = { .now }
    ) {
        self.settings = settings
        self.authenticate = authenticate
        self.now = now
    }

    func unlock() async -> Bool {
        guard settings.requiresAuthentication else { return true }
        if let lastUse, now() - lastUse < Self.gracePeriod {
            self.lastUse = now()
            return true
        }
        guard await authenticate(String(localized: "show your clipboard history")) else { return false }
        lastUse = now()
        return true
    }

    func lock() { lastUse = nil }

    /// Always asks, so nobody else can switch the protection off.
    func setRequired(_ isRequired: Bool) async {
        guard isRequired != settings.requiresAuthentication,
              await authenticate(String(localized: "change the protection of your history")) else { return }
        settings.requiresAuthentication = isRequired
        lock()
    }

    private static func askSystem(reason: String) async -> Bool {
        let result = try? await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        return result ?? false
    }
}
