import Foundation

/// The app that was frontmost when something was copied.
nonisolated struct ClipSource: Equatable, Sendable {
    var bundleID: String?
    var name: String?
}
