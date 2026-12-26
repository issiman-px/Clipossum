import SwiftUI

/// Turns encryption of the stored history on and off.
struct EncryptionToggle: View {
    let controller: AppController

    @State private var isEncrypted = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    var body: some View {
        Toggle(isOn: Binding(get: { isEncrypted }, set: change)) {
            Text("Encrypt History")
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            } else {
                Text("Quantum-safe with ML-KEM-1024 and AES-256. The key is bound to this Mac. Without a recovery code, the history cannot be read anywhere else.")
            }
        }
        .disabled(isWorking || KeyVault.isSupported == false)
        .task { isEncrypted = await controller.isHistoryEncrypted }

        if isEncrypted, isWorking == false { RecoveryCodeRow(controller: controller) }
    }

    private func change(to newValue: Bool) {
        isWorking = true
        isEncrypted = newValue
        Task {
            do {
                try await controller.setHistoryEncrypted(newValue)
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
            isEncrypted = await controller.isHistoryEncrypted
            isWorking = false
        }
    }
}
