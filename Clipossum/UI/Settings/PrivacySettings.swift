import SwiftUI
import UniformTypeIdentifiers

struct PrivacySettings: View {
    @Bindable var settings: AppSettings
    let controller: AppController

    @State private var isChoosingApp = false

    var body: some View {
        Form {
            Section {
                PasteboardAccessRow()
                Toggle(isOn: Binding(get: { settings.requiresAuthentication }, set: setProtected)) {
                    Text("Require Touch ID or Password")
                    Text("Asks before the history opens, then again after five minutes without use.")
                }
                Picker(selection: $settings.retentionDays) {
                    ForEach(AppSettings.retentionPeriods, id: \.self) { days in
                        days == 0 ? Text("Never") : Text("After \(days) days")
                    }
                } label: {
                    Text("Delete Clips Automatically")
                    Text("Counts from the last use. Pinned clips are kept.")
                }
            }
            Section {
                EncryptionToggle(controller: controller)
            } footer: {
                Text("The history stays on this Mac and is never transmitted. Even when encrypted, the type, size and time of clips remain readable. Content that password managers mark as confidential is not stored.")
            }
            Section("Never Record From") {
                ForEach(settings.excludedApps, id: \.self) { bundleID in
                    ExcludedAppRow(bundleID: bundleID) { remove(bundleID) }
                }
                Button("Add App …", systemImage: "plus", action: chooseApp)
            }
        }
        .formStyle(.grouped)
        .onChange(of: settings.retentionDays) { controller.applyRetention() }
        .fileImporter(isPresented: $isChoosingApp, allowedContentTypes: [.application], onCompletion: add)
        .fileDialogDefaultDirectory(.applicationDirectory)
    }

    private func setProtected(_ isProtected: Bool) {
        Task { await controller.setRequiresAuthentication(isProtected) }
    }

    private func chooseApp() { isChoosingApp = true }

    private func add(_ result: Result<URL, any Error>) {
        guard case .success(let url) = result,
              let bundleID = Bundle(url: url)?.bundleIdentifier,
              settings.excludedApps.contains(bundleID) == false else { return }
        settings.excludedApps.append(bundleID)
    }

    private func remove(_ bundleID: String) {
        settings.excludedApps.removeAll { $0 == bundleID }
    }
}
