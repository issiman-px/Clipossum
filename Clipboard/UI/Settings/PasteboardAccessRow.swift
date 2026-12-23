import SwiftUI

/// Without unrestricted access macOS may ask again each time something is copied.
struct PasteboardAccessRow: View {
    @State private var isUnrestricted = PasteboardPermission.isUnrestricted

    var body: some View {
        LabeledContent {
            if isUnrestricted {
                Label("Allowed", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Open …", action: PasteboardPermission.openSystemSettings)
            }
        } label: {
            Text("Clipboard Access")
            Text("If macOS asks whenever you copy, allow it permanently here.")
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isUnrestricted = PasteboardPermission.isUnrestricted
        }
    }
}
