import SwiftUI

/// Large preview of the selected clip. Loads the content only while it is visible.
struct ClipDetail: View {
    let item: ClipItem?
    let store: ClipStore

    @State private var content: ClipContent?

    var body: some View {
        VStack(spacing: 0) {
            if let item, let content {
                ClipPreview(kind: item.kind, content: content)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .id(item.id)
                Divider()
                ClipMetadata(item: item)
            }
        }
        .task(id: item?.id) { await load() }
    }

    private func load() async {
        guard let id = item?.id else {
            content = nil
            return
        }
        let loaded = try? await store.content(of: id)
        guard Task.isCancelled == false else { return }
        content = loaded
    }
}
