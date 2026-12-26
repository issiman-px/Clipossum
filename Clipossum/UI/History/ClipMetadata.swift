import SwiftUI

struct ClipMetadata: View {
    let item: ClipItem

    var body: some View {
        HStack(spacing: Design.spacing) {
            AppIcon(bundleID: item.sourceBundleID, size: 18)
            Text(item.sourceName ?? item.kind.title)
            Spacer()
            Text(details)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .padding(.horizontal, Design.padding)
        .padding(.vertical, 10)
    }

    private var details: String {
        let date = item.lastUsedAt.formatted(date: .abbreviated, time: .shortened)
        guard item.byteCount > 0 else { return date }
        return "\(item.byteCount.formatted(.byteCount(style: .file))) · \(date)"
    }
}
