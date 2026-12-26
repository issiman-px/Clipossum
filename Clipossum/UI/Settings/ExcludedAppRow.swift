import SwiftUI

struct ExcludedAppRow: View {
    let bundleID: String
    let onRemove: () -> Void

    var body: some View {
        HStack {
            AppIcon(bundleID: bundleID, size: 22)
            Text(AppIconProvider.name(for: bundleID))
            Spacer()
            Button("Remove", systemImage: "minus.circle", action: onRemove)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
    }
}
