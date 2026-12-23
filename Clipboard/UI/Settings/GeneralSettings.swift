import SwiftUI

struct GeneralSettings: View {
    @Bindable var settings: AppSettings
    let controller: AppController

    @State private var isConfirmingClear = false

    var body: some View {
        Form {
            Section {
                LoginItemToggle()
                Toggle("Confirm Copies at the Notch or Dynamic Island", isOn: $settings.showsNotchFeedback)
                if CopyFeedback.supportsSystemIsland {
                    Toggle(isOn: $settings.usesSystemIsland) {
                        Text("Use the System’s Dynamic Island")
                        Text("Clipboard then stays visible in the Dynamic Island.")
                    }
                    .disabled(settings.showsNotchFeedback == false)
                }
            }
            Section {
                Toggle(isOn: $settings.pastesAutomatically) {
                    Text("Paste Directly")
                    Text("Without an active text field, clips are only copied.")
                }
                PermissionRow()
            }
            Section {
                Toggle(isOn: $settings.recognizesImageText) {
                    Text("Find Text in Images")
                    Text("Reads copied images on this Mac, so the search finds them.")
                }
            }
            Section {
                Picker("Clips to Keep", selection: $settings.historyLimit) {
                    ForEach(AppSettings.historyLimits, id: \.self) { limit in
                        Text(limit, format: .number)
                    }
                }
                LabeledContent {
                    Button("Clear …", role: .destructive, action: confirmClear)
                } label: {
                    Text("History")
                    Text("Pinned clips are always kept.")
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: settings.historyLimit) { controller.applyHistoryLimit() }
        .onChange(of: settings.showsNotchFeedback) { controller.updateSystemIsland() }
        .onChange(of: settings.usesSystemIsland) { controller.updateSystemIsland() }
        .onChange(of: settings.recognizesImageText) { controller.updateImageText() }
        .confirmationDialog("Clear the history?", isPresented: $isConfirmingClear) {
            Button("Clear", role: .destructive, action: controller.clearHistory)
        } message: {
            Text("All clips that are not pinned are deleted permanently.")
        }
    }

    private func confirmClear() { isConfirmingClear = true }
}
