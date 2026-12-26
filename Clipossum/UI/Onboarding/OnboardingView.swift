import SwiftUI

/// One-page setup shown on first launch.
struct OnboardingView: View {
    @Bindable var settings: AppSettings
    let controller: AppController
    let onFinish: () -> Void

    @State private var startsAtLogin = true
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: Design.padding) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 84, height: 84)
                .accessibilityHidden(true)
            VStack(spacing: 4) {
                Text("Welcome to Clipossum")
                    .font(.title.bold())
                Text("Everything you copy stays within reach.")
                    .foregroundStyle(.secondary)
            }
            Form {
                LabeledContent("Open History") {
                    ShortcutRecorder(action: .openHistory, controller: controller)
                }
                Toggle("Start at Login", isOn: $startsAtLogin)
                Toggle("Confirm Copies at the Notch or Dynamic Island", isOn: $settings.showsNotchFeedback)
                PermissionRow()
                PasteboardAccessRow()
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .scrollContentBackground(.hidden)

            if let errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            Button("Get Started", action: finish)
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
                .keyboardShortcut(.defaultAction)
        }
        .padding(28)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func finish() {
        if startsAtLogin, LoginItem.isEnabled == false {
            do {
                try LoginItem.setEnabled(true)
            } catch {
                // Shown once. The next click continues without autostart.
                errorMessage = String(localized: "Could not start at login: \(error.localizedDescription)")
                startsAtLogin = false
                return
            }
        }
        onFinish()
    }
}
