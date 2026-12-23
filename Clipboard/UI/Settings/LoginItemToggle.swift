import SwiftUI

/// Mirrors the login item state of the system, which can also change in System Settings.
struct LoginItemToggle: View {
    @State private var isEnabled = LoginItem.isEnabled
    @State private var errorMessage: String?

    var body: some View {
        Toggle(isOn: $isEnabled) {
            Text("Start at Login")
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            } else if LoginItem.needsApproval {
                Text("Please allow this in System Settings under Login Items.")
            }
        }
        .onChange(of: isEnabled) { _, newValue in update(newValue) }
    }

    private func update(_ newValue: Bool) {
        guard newValue != LoginItem.isEnabled else { return }
        do {
            try LoginItem.setEnabled(newValue)
            errorMessage = nil
            if LoginItem.needsApproval { LoginItem.openSystemSettings() }
        } catch {
            errorMessage = error.localizedDescription
            isEnabled = LoginItem.isEnabled
        }
    }
}
