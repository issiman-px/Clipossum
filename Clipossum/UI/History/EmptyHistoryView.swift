import SwiftUI

struct EmptyHistoryView: View {
    let query: String
    let filter: HistoryFilter

    var body: some View {
        if query.isEmpty == false {
            ContentUnavailableView.search(text: query)
        } else if filter == .all {
            ContentUnavailableView(
                "Nothing Copied Yet",
                systemImage: "list.clipboard",
                description: Text("Copy something with ⌘C and it appears here.")
            )
        } else {
            ContentUnavailableView("No Clips", systemImage: "line.3.horizontal.decrease")
        }
    }
}
