import ActivityKit
import OSLog

/// Shows copy confirmations in the system's own Dynamic Island.
///
/// The system may only allow starting an activity while the app is in the foreground. One activity is
/// therefore kept and updated. Callers must be ready to draw the confirmation themselves.
@available(macOS 27.3, *)
final class SystemIsland {
    private typealias CopyActivity = Activity<CopyActivityAttributes>

    private var resetTask: Task<Void, Never>?
    private let logger = Logger(category: "SystemIsland")

    private static let displayTime = Duration.seconds(3)
    private static let maximumTextLength = 120

    /// Returns whether an activity is running afterwards. One from an earlier launch is continued.
    @discardableResult
    func prepare() -> Bool {
        if Self.runningActivity != nil { return true }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
        do {
            _ = try CopyActivity.request(
                attributes: CopyActivityAttributes(),
                content: ActivityContent(state: .idle, staleDate: nil)
            )
            return true
        } catch {
            logger.info("The system island is unavailable: \(error.localizedDescription)")
            return false
        }
    }

    /// Returns `false` if the system cannot show the message.
    func show(_ message: NotchMessage, includesText: Bool) async -> Bool {
        guard prepare() else { return false }
        resetTask?.cancel()

        let state = CopyActivityAttributes.ContentState(
            kind: message.kind,
            text: includesText ? String(message.text.prefix(Self.maximumTextLength)) : nil
        )
        guard await Self.update(to: state, isAlerting: true) else { return false }

        // The copied text should not stay with the system longer than necessary.
        resetTask = Task {
            try? await Task.sleep(for: Self.displayTime)
            guard Task.isCancelled == false else { return }
            _ = await Self.update(to: .idle, isAlerting: false)
        }
        return true
    }

    func end() async {
        resetTask?.cancel()
        await Self.endAll()
    }

    // MARK: - Activity access

    // `Activity` is not `Sendable`, so it is looked up where it is needed and never stored.

    nonisolated private static var runningActivity: CopyActivity? {
        CopyActivity.activities.first { $0.activityState == .active || $0.activityState == .stale }
    }

    @concurrent
    nonisolated private static func update(
        to state: CopyActivityAttributes.ContentState, isAlerting: Bool
    ) async -> Bool {
        guard let activity = runningActivity else { return false }
        let alert = AlertConfiguration(title: "Clipboard", body: "Copied", sound: .named("Silence.wav"))
        await activity.update(
            ActivityContent(state: state, staleDate: nil), alertConfiguration: isAlerting ? alert : nil
        )
        return true
    }

    @concurrent
    nonisolated private static func endAll() async {
        for activity in CopyActivity.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
