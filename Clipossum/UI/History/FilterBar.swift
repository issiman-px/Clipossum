import SwiftUI

struct FilterBar: View {
    @Bindable var model: HistoryModel

    var body: some View {
        HStack(spacing: 4) {
            ForEach(HistoryFilter.allCases, id: \.self) { filter in
                FilterChip(filter: filter, isSelected: filter == model.filter) { model.filter = filter }
            }
            Spacer(minLength: 0)
            if model.apps.isEmpty == false {
                AppFilterMenu(selection: $model.appID, apps: model.apps)
            }
        }
        .padding(.horizontal, Design.padding)
        .padding(.bottom, Design.spacing + 2)
    }
}
