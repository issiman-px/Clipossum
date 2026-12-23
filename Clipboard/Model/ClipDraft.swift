import Foundation

/// A fully analysed clip, ready to be stored.
nonisolated struct ClipDraft: Equatable, Sendable {
    let kind: ClipKind
    let content: ClipContent
    let preview: String
    let searchText: String
    let thumbnail: Data?
    let source: ClipSource
}
