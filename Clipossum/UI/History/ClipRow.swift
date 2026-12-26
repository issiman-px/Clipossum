import SwiftUI

struct ClipRow: View {
    let item: ClipItem
    let position: Int?
    let isSelected: Bool
    let model: HistoryModel

    var body: some View {
        Button(action: choose) {
            HStack(spacing: 10) {
                ClipIcon(item: item, store: model.store)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.preview)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if item.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(.tint)
                        .accessibilityLabel("Pinned")
                }
                if let queuePosition = model.queuePosition(of: item) {
                    Text(queuePosition, format: .number)
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(.tint, in: .capsule)
                        .accessibilityLabel("Number \(queuePosition) in the queue")
                } else if let position {
                    Text("⌘\(position)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.tint.opacity(isSelected ? 0.24 : 0), in: .rect(cornerRadius: Design.rowRadius))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onContinuousHover { phase in
            if case .active = phase { model.hover(over: item) }
        }
        .contextMenu {
            Button("Paste", systemImage: "doc.on.clipboard", action: paste)
            Button("Copy Only", systemImage: "doc.on.doc", action: copy)
            Button(action: pastePlainText) {
                Label(
                    item.kind == .image ? "Paste Text from Image" : "Paste as Plain Text" as LocalizedStringKey,
                    systemImage: "textformat"
                )
            }
            Button(action: toggleQueued) {
                Label(
                    model.queuePosition(of: item) == nil ? "Add to Queue" : "Remove from Queue" as LocalizedStringKey,
                    systemImage: "text.line.last.and.arrowtriangle.forward"
                )
            }
            if let sourceName = item.sourceName, model.appID == nil {
                Button("Show Only \(sourceName)", systemImage: "line.3.horizontal.decrease", action: showOnlyApp)
            }
            Divider()
            Button(action: togglePin) {
                Label(
                    item.isPinned ? "Unpin" : "Pin" as LocalizedStringKey,
                    systemImage: item.isPinned ? "pin.slash" : "pin"
                )
            }
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
        }
    }

    private var subtitle: String {
        let time = item.lastUsedAt.formatted(.relative(presentation: .named))
        return [item.sourceName, time].compactMap(\.self).joined(separator: " · ")
    }

    /// ⌘ and click marks several clips, as in the Finder.
    private func choose() {
        if NSEvent.modifierFlags.contains(.command) { toggleQueued() } else { paste() }
    }

    private func paste() { model.choose(item) }
    private func toggleQueued() { model.toggleQueued(item) }
    private func showOnlyApp() { model.appID = item.sourceBundleID }
    private func copy() { model.choose(item, action: .copyOnly) }
    private func pastePlainText() { model.choose(item, action: .plainText) }
    private func togglePin() { Task { await model.togglePin(item) } }
    private func delete() { Task { await model.delete(item) } }
}
