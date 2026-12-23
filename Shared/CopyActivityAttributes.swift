import ActivityKit

/// Data the app hands to the system's Dynamic Island.
@available(macOS 27.3, *)
nonisolated struct CopyActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        /// `nil` between two copies.
        var kind: ClipKind?
        var text: String?

        static let idle = ContentState()
    }
}
