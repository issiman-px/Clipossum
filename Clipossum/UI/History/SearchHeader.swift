import SwiftUI

struct SearchHeader: View {
    @Binding var query: String
    let presentationCount: Int

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: Design.spacing) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search, or @App", text: $query)
                .textFieldStyle(.plain)
                .focused($isFocused)
            if query.isEmpty == false {
                Button("Clear Search", systemImage: "xmark.circle.fill", action: clear)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.title2)
        .padding(.horizontal, Design.padding + 4)
        .padding(.top, Design.padding + 2)
        .padding(.bottom, Design.spacing + 2)
        .onChange(of: presentationCount, initial: true) { isFocused = true }
    }

    private func clear() {
        query = ""
        isFocused = true
    }
}
