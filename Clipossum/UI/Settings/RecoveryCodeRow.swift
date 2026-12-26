import SwiftUI

/// Creates the code that opens an encrypted history on another Mac.
struct RecoveryCodeRow: View {
    let controller: AppController

    @State private var hasCode = false
    @State private var code: RecoveryCode?
    @State private var isShowingCode = false
    @State private var errorMessage: String?

    var body: some View {
        LabeledContent {
            Button(action: create) {
                hasCode ? Text("Replace …") : Text("Create …")
            }
        } label: {
            Text("Recovery Code")
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            } else if hasCode {
                Text("Created. A new code makes the old one invalid.")
            } else {
                Text("Opens the history on another Mac or after erasing this one.")
            }
        }
        .task { hasCode = await controller.hasRecoveryCode }
        .sheet(isPresented: $isShowingCode, onDismiss: forgetCode) {
            if let code { RecoveryCodeSheet(code: code, controller: controller) }
        }
    }

    private func create() {
        Task {
            do {
                guard let newCode = try await controller.createRecoveryCode() else { return }
                errorMessage = nil
                code = newCode
                hasCode = true
                isShowingCode = true
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func forgetCode() { code = nil }
}
