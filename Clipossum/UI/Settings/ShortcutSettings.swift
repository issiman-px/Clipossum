import SwiftUI

struct ShortcutSettings: View {
    let controller: AppController

    var body: some View {
        Form {
            Section("Everywhere") {
                ForEach(ShortcutAction.allCases.filter(\.isGlobal)) { action in
                    LabeledContent(action.title) {
                        ShortcutRecorder(action: action, controller: controller)
                    }
                }
            }
            Section("While the History Is Open") {
                ForEach(ShortcutAction.allCases.filter { $0.isGlobal == false }) { action in
                    LabeledContent(action.title) {
                        ShortcutRecorder(action: action, controller: controller)
                    }
                }
            }
            Section {
                Button("Restore Defaults", action: controller.resetShortcuts)
            }
        }
        .formStyle(.grouped)
    }
}
