import SwiftUI

struct ColorPreview: View {
    let color: Color
    let text: String

    var body: some View {
        VStack(spacing: Design.padding) {
            RoundedRectangle(cornerRadius: 20)
                .fill(color)
                .stroke(.separator)
                .frame(maxWidth: 220, maxHeight: 160)
                .accessibilityHidden(true)
            Text(text)
                .font(.title3.monospaced())
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Design.padding)
    }
}
