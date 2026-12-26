import SwiftUI

/// Shows a thumbnail for images, a swatch for colours and a symbol for everything else.
struct ClipIcon: View {
    let item: ClipItem
    let store: ClipStore

    @State private var thumbnail: CGImage?

    var body: some View {
        ZStack {
            if let thumbnail {
                Image(decorative: thumbnail, scale: 2)
                    .resizable()
                    .scaledToFill()
            } else if let color = Color(clipText: item.preview), item.kind == .color {
                color
            } else {
                Rectangle()
                    .fill(.primary.opacity(0.07))
                Image(systemName: item.kind.symbolName)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: Design.rowIconSize, height: Design.rowIconSize)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityLabel(item.kind.title)
        .task(id: item.id) { await loadThumbnail() }
    }

    private func loadThumbnail() async {
        guard item.kind == .image,
              let data = try? await store.thumbnail(of: item.id) else { return }
        thumbnail = await ImageCoder.preview(of: data, maxPixelSize: 96)
    }
}
