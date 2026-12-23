import SwiftUI

struct FilterBar: View {
    @Binding var selection: HistoryFilter

    var body: some View {
        HStack(spacing: 4) {
            ForEach(HistoryFilter.allCases, id: \.self) { filter in
                FilterChip(filter: filter, isSelected: filter == selection) { selection = filter }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Design.padding)
        .padding(.bottom, Design.spacing + 2)
    }
}
