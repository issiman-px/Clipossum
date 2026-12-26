import SwiftUI

struct ClipPreview: View {
    let kind: ClipKind
    let content: ClipContent

    var body: some View {
        if content.fileURLs.isEmpty == false {
            FilePreview(urls: content.fileURLs)
        } else if let image = content.image {
            ImagePreview(data: image, text: content.recognizedText)
        } else if let text = content.text {
            if kind == .color, let color = Color(clipText: text.trimmingCharacters(in: .whitespacesAndNewlines)) {
                ColorPreview(color: color, text: text)
            } else {
                TextPreview(text: text, isMonospaced: kind == .code)
            }
        }
    }
}
