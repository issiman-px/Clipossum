import Foundation
@testable import Clipboard

extension ClipDraft {
    static func sample(_ text: String, rtf: Data? = nil) -> ClipDraft {
        ClipDraft(
            kind: ContentClassifier.kind(of: text),
            content: ClipContent(text: text, rtf: rtf),
            preview: text,
            searchText: SearchText.normalize(text),
            thumbnail: nil,
            source: ClipSource(bundleID: "com.example.app", name: "Beispiel")
        )
    }
}
