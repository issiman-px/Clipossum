import SwiftUI

struct HistoryView: View {
    @Bindable var model: HistoryModel

    var body: some View {
        VStack(spacing: 0) {
            SearchHeader(query: $model.query, presentationCount: model.presentationCount)
            FilterBar(selection: $model.filter)
            Divider()
            HStack(spacing: 0) {
                ClipList(model: model)
                    .frame(width: Design.listWidth)
                Divider()
                ClipDetail(item: model.selectedItem, store: model.store)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            HistoryFooter(model: model)
        }
        .frame(width: Design.panelSize.width, height: Design.panelSize.height)
        .glassEffect(.regular, in: .rect(cornerRadius: Design.panelRadius))
        .clipShape(.rect(cornerRadius: Design.panelRadius))
    }
}
