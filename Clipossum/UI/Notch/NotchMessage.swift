import AppKit

/// Content of one short confirmation at the notch.
struct NotchMessage {
    let kind: ClipKind
    let text: String
    let thumbnail: CGImage?
    let appIcon: NSImage?

    init(draft: ClipDraft) {
        kind = draft.kind
        text = draft.preview
        thumbnail = draft.thumbnail.flatMap { ImageCoder.downsample($0, maxPixelSize: 64) }
        appIcon = AppIconProvider.icon(for: draft.source.bundleID)
    }

    /// Pass `isNext` to announce the clip that the queue pastes next.
    init(item: ClipItem, isNext: Bool = false) {
        kind = item.kind
        text = isNext ? String(localized: "Next: \(item.preview)") : item.preview
        thumbnail = nil
        appIcon = AppIconProvider.icon(for: item.sourceBundleID)
    }
}
