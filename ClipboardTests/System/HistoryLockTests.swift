import Foundation
import Testing
@testable import Clipboard

final class HistoryLockTests {
    private let suite = "tests-\(UUID().uuidString)"
    private let settings: AppSettings
    private var now = ContinuousClock.now
    private var requestCount = 0
    private var isAccepted = true

    private lazy var lock = HistoryLock(
        settings: settings,
        authenticate: { @MainActor [unowned self] _ in
            requestCount += 1
            return isAccepted
        },
        now: { [unowned self] in now }
    )

    init() throws {
        settings = AppSettings(defaults: try #require(UserDefaults(suiteName: suite)))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    @Test func neverAsksWhenTurnedOff() async {
        #expect(await lock.unlock())
        #expect(requestCount == 0)
    }

    @Test func asksAgainAfterGracePeriod() async {
        settings.requiresAuthentication = true
        #expect(await lock.unlock())
        now += HistoryLock.gracePeriod - .seconds(1)
        #expect(await lock.unlock())
        #expect(requestCount == 1)

        now += HistoryLock.gracePeriod
        #expect(await lock.unlock())
        #expect(requestCount == 2)
    }

    @Test func staysClosedWhenRejected() async {
        settings.requiresAuthentication = true
        isAccepted = false
        #expect(await lock.unlock() == false)
        isAccepted = true
        #expect(await lock.unlock())
        lock.lock()
        isAccepted = false
        #expect(await lock.unlock() == false)
    }

    @Test func protectionCannotBeRemovedWithoutPermission() async {
        await lock.setRequired(true)
        #expect(settings.requiresAuthentication)
        isAccepted = false
        await lock.setRequired(false)
        #expect(settings.requiresAuthentication)
    }
}
