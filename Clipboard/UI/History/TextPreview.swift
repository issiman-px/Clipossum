import SwiftUI

struct TextPreview: View {
    let text: String
    let isMonospaced: Bool

    /// Laying out very long text is slow, and nobody reads it all in a preview.
    private static let maximumLength = 10_000

    var body: some View {
        ScrollView {
            Text(text.prefix(Self.maximumLength))
                .font(isMonospaced ? .callout.monospaced() : .body)
                .lineSpacing(2)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Design.padding)
        }
    }
}
