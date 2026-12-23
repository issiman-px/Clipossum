import Foundation

/// Lightweight list entry. The full content stays in the database until it is needed.
nonisolated struct ClipItem: Identifiable, Equatable, Sendable {
    let id: Int64
    let kind: ClipKind
    let preview: String
    let lastUsedAt: Date
    let isPinned: Bool
    let sourceBundleID: String?
    let sourceName: String?
    let byteCount: Int
    let useCount: Int
}
