import SwiftUI

/// Icon of an installed app. Shows nothing if the app was removed.
struct AppIcon: View {
    let bundleID: String?
    let size: Double

    var body: some View {
        if let icon = AppIconProvider.icon(for: bundleID, size: size) {
            Image(nsImage: icon)
                .accessibilityHidden(true)
        }
    }
}
