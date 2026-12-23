import SwiftUI

/// Shows whether automatic pasting is allowed and updates as soon as the user grants it.
struct PermissionRow: View {
    @State private var isGranted = AccessibilityPermission.isGranted

    var body: some View {
        LabeledContent {
            if isGranted {
                Label("Allowed", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Allow …", action: AccessibilityPermission.request)
            }
        } label: {
            Text("Accessibility")
            Text("Needed to paste clips directly into text fields.")
        }
        .task { await observePermission() }
    }

    /// macOS offers no notification for this. The loop ends when the row disappears.
    private func observePermission() async {
        while Task.isCancelled == false {
            isGranted = AccessibilityPermission.isGranted
            try? await Task.sleep(for: .seconds(1))
        }
    }
}
