import SwiftUI

struct ClipList: View {
    let model: HistoryModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(model.items.enumerated(), id: \.element.id) { index, item in
                        ClipRow(
                            item: item,
                            position: index < 9 ? index + 1 : nil,
                            isSelected: item.id == model.selectedID,
                            model: model
                        )
                        .onAppear { model.loadMoreIfNeeded(after: item) }
                    }
                }
                .padding(Design.spacing)
            }
            .onChange(of: model.selectedID) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
        }
        .overlay {
            if model.items.isEmpty { EmptyHistoryView(query: model.query, filter: model.filter) }
        }
    }
}
