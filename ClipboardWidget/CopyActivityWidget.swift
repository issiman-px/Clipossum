import SwiftUI
import WidgetKit

@main
struct ClipboardWidgets: WidgetBundle {
    var body: some Widget {
        CopyActivityWidget()
    }
}

/// Draws the copy confirmation inside the system's Dynamic Island.
struct CopyActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CopyActivityAttributes.self) { context in
            // This version can appear on the lock screen, so it never shows the copied text.
            Label(context.state.title, systemImage: context.state.symbolName)
                .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbolName)
                        .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CopyCheckmark(isVisible: context.state.kind != nil)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.text ?? context.state.title)
                        .font(.callout)
                        .lineLimit(1)
                        .privacySensitive()
                }
            } compactLeading: {
                Image(systemName: context.state.symbolName)
            } compactTrailing: {
                CopyCheckmark(isVisible: context.state.kind != nil)
            } minimal: {
                Image(systemName: context.state.symbolName)
            }
        }
    }
}

private struct CopyCheckmark: View {
    let isVisible: Bool

    var body: some View {
        if isVisible {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .accessibilityLabel("Copied")
        }
    }
}

private extension CopyActivityAttributes.ContentState {
    var symbolName: String { kind?.symbolName ?? "doc.on.clipboard" }
    var title: String { kind.map { String(localized: "\($0.title) copied") } ?? "Clipboard" }
}
