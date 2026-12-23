import SwiftUI

struct SettingsView: View {
    let controller: AppController

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                GeneralSettings(settings: controller.settings, controller: controller)
            }
            Tab("Shortcuts", systemImage: "keyboard") {
                ShortcutSettings(controller: controller)
            }
            Tab("Privacy", systemImage: "hand.raised") {
                PrivacySettings(settings: controller.settings, controller: controller)
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .frame(width: 720, height: 480)
    }
}
