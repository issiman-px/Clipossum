import Foundation

/// Turns raw pasteboard content into a storable draft.
nonisolated enum ClipAnalyzer {
    private static let previewLength = 200
    private static let searchLength = 20_000
    private static let thumbnailPixels = 96

    /// Runs off the main actor because image conversion can be expensive.
    @concurrent
    static func draft(from raw: ClipContent, source: ClipSource) async -> ClipDraft? {
        if raw.fileURLs.isEmpty == false { return fileDraft(raw, source: source) }
        if let text = raw.text { return textDraft(raw, text: text, source: source) }
        if let image = raw.image { return imageDraft(image, source: source) }
        return nil
    }

    private static func textDraft(_ raw: ClipContent, text: String, source: ClipSource) -> ClipDraft {
        ClipDraft(
            kind: ContentClassifier.kind(of: text),
            content: raw,
            preview: singleLine(text),
            searchText: SearchText.normalize(String(text.prefix(searchLength))),
            thumbnail: nil,
            source: source
        )
    }

    private static func fileDraft(_ raw: ClipContent, source: ClipSource) -> ClipDraft {
        let names = raw.fileURLs.map(\.lastPathComponent)
        let paths = raw.fileURLs.map { $0.path(percentEncoded: false) }
        return ClipDraft(
            kind: .file,
            content: raw,
            preview: singleLine(names.joined(separator: ", ")),
            searchText: SearchText.normalize(String(paths.joined(separator: "\n").prefix(searchLength))),
            thumbnail: nil,
            source: source
        )
    }

    private static func imageDraft(_ image: Data, source: ClipSource) -> ClipDraft? {
        guard let png = ImageCoder.pngData(from: image) else { return nil }
        let size = ImageCoder.pixelSize(of: png)
        let preview = size.map { String(localized: "Image \($0.width.description) × \($0.height.description)") }
            ?? ClipKind.image.title
        let thumbnail = ImageCoder.downsample(png, maxPixelSize: thumbnailPixels)
            .flatMap { ImageCoder.pngData(from: $0) }
        return ClipDraft(
            kind: .image,
            content: ClipContent(image: png),
            preview: preview,
            searchText: SearchText.normalize("\(preview) \(source.name ?? "")"),
            thumbnail: thumbnail,
            source: source
        )
    }

    private static func singleLine(_ text: String) -> String {
        text.prefix(previewLength * 4)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .prefix(previewLength)
            .description
    }
}
