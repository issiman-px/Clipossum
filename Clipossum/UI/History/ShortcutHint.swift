import SwiftUI

struct ShortcutHint: View {
    let keys: String
    let title: LocalizedStringResource

    var body: some View {
        HStack(spacing: 6) {
            Text(keys)
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.primary.opacity(0.08), in: .rect(cornerRadius: 5))
            Text(title)
        }
        .accessibilityElement(children: .combine)
    }
}
