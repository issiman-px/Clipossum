import CryptoKit
import Foundation

/// Everything needed to put a clip back on the pasteboard.
nonisolated struct ClipContent: Equatable, Sendable {
    var text: String?
    var rtf: Data?
    var html: Data?
    var image: Data?
    var fileURLs: [URL] = []
    /// Text found inside `image`. `nil` until the image was examined.
    var recognizedText: String?

    var byteCount: Int {
        (text?.utf8.count ?? 0) + (rtf?.count ?? 0) + (html?.count ?? 0) + (image?.count ?? 0)
    }

    /// Identifies equal content. Formatting is ignored, so the same text is stored only once.
    var fingerprint: String {
        var hasher = SHA256()
        if fileURLs.isEmpty == false {
            hasher.update(data: Data("file".utf8))
            for url in fileURLs {
                hasher.update(data: Data(url.absoluteString.utf8))
                hasher.update(data: Data([0]))
            }
        } else if let text {
            hasher.update(data: Data("text".utf8))
            hasher.update(data: Data(text.utf8))
        } else if let image {
            hasher.update(data: Data("image".utf8))
            hasher.update(data: image)
        }
        return Data(hasher.finalize()).base64EncodedString()
    }
}
