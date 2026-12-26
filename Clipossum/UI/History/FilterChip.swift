import SwiftUI

struct FilterChip: View {
    let filter: HistoryFilter
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(filter.title, action: action)
            .buttonStyle(.plain)
            .font(.callout)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(background, in: .capsule)
            .contentShape(.capsule)
            .onHover { isHovered = $0 }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: AnyShapeStyle {
        if isSelected {
            AnyShapeStyle(.tint)
        } else {
            AnyShapeStyle(.primary.opacity(isHovered ? 0.08 : 0))
        }
    }
}
