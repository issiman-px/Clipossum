import AppKit

/// Watches the pasteboard's change counter.
///
/// macOS sends no notification when something is copied. Comparing one integer is the cheapest
/// alternative, and the generous tolerance lets the system combine wake-ups to save energy.
final class ClipboardMonitor {
    private let pasteboard: NSPasteboard
    private let onChange: () async -> Void
    private var lastChangeCount: Int
    private var task: Task<Void, Never>?

    private static let tolerance = Duration.milliseconds(150)
    private static let idleThreshold = 30.0

    init(pasteboard: NSPasteboard = .general, onChange: @escaping () async -> Void) {
        self.pasteboard = pasteboard
        self.onChange = onChange
        lastChangeCount = pasteboard.changeCount
    }

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while Task.isCancelled == false {
                try? await Task.sleep(for: Self.interval(idleTime: Self.idleTime), tolerance: Self.tolerance)
                guard Task.isCancelled == false, let self else { return }
                await self.poll()
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    /// Call after writing to the pasteboard, so the app does not record its own changes.
    func skipCurrentContent() {
        lastChangeCount = pasteboard.changeCount
    }

    /// Checks less often while nobody uses the Mac. Kept short enough to notice the first copy quickly.
    static func interval(idleTime: TimeInterval) -> Duration {
        idleTime < idleThreshold ? .milliseconds(400) : .seconds(1)
    }

    /// Seconds since the last keyboard or pointer input.
    private static var idleTime: TimeInterval {
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    func poll() async {
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount
        await onChange()
    }
}
