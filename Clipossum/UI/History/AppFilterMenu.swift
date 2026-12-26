import SwiftUI

/// Limits the history to clips from one app.
struct AppFilterMenu: View {
    @Binding var selection: SourceApp.ID?
    let apps: [SourceApp]

    var body: some View {
        Menu {
            Picker("App", selection: $selection) {
                Text("All Apps").tag(SourceApp.ID?.none)
                Divider()
                ForEach(apps) { app in
                    Label {
                        Text(verbatim: "\(app.name) (\(app.clipCount.formatted()))")
                    } icon: {
                        AppIcon(bundleID: app.id, size: 16)
                    }
                    .tag(Optional(app.id))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 5) {
                if let selectedApp {
                    AppIcon(bundleID: selectedApp.id, size: 16)
                    Text(verbatim: selectedApp.name)
                } else {
                    Text("All Apps")
                }
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(.primary.opacity(selectedApp == nil ? 0 : 0.1), in: .capsule)
            .contentShape(.capsule)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .font(.callout)
        .foregroundStyle(selectedApp == nil ? .secondary : .primary)
        .fixedSize()
        .accessibilityLabel("App")
        .accessibilityValue(selectedApp?.name ?? String(localized: "All Apps"))
    }

    private var selectedApp: SourceApp? { apps.first { $0.id == selection } }
}
