import Foundation
@testable import Clipossum

extension ClipDraft {
    static func sample(
        _ text: String, rtf: Data? = nil, source: ClipSource = ClipSource(bundleID: "com.example.app", name: "Beispiel")
    ) -> ClipDraft {
        ClipDraft(
            kind: ContentClassifier.kind(of: text),
            content: ClipContent(text: text, rtf: rtf),
            preview: text,
            searchText: SearchText.normalize(text),
            thumbnail: nil,
            source: source
        )
    }
}
