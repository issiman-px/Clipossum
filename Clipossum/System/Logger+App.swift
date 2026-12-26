import Foundation
import OSLog

nonisolated extension Logger {
    /// Copied content must never appear in a log message.
    init(category: String) {
        self.init(subsystem: Bundle.main.bundleIdentifier ?? "Clipossum", category: category)
    }
}
