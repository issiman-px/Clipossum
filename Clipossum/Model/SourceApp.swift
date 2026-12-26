import Foundation

/// An app that clips were copied from.
nonisolated struct SourceApp: Identifiable, Hashable, Sendable {
    /// The bundle identifier.
    let id: String
    let name: String
    let clipCount: Int
}
