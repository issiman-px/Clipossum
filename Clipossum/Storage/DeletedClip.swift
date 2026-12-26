import Foundation

/// Snapshot kept in memory so that a deletion can be undone.
nonisolated struct DeletedClip: Sendable {
    let draft: ClipDraft
    let lastUsedAt: Date
    let isPinned: Bool
    let useCount: Int
}
