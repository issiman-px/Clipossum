import SwiftUI

struct RecoveryCodeSheet: View {
    let code: RecoveryCode
    let controller: AppController

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Design.padding) {
            Text("Your Recovery Code")
                .font(.title2.bold())
            Text("Keep it in a password manager or on paper. It is shown only once, and anyone who has it and your files can read the history.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(code.text)
                .font(.title3.monospaced())
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.primary.opacity(0.06), in: .rect(cornerRadius: Design.rowRadius))
            HStack {
                Button("Copy", systemImage: "doc.on.doc", action: copy)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func copy() { controller.copyConfidentially(code.text) }
}
