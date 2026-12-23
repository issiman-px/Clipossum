import SwiftUI

struct ClipMetadata: View {
    let item: ClipItem

    var body: some View {
        HStack(spacing: Design.spacing) {
            if let icon = AppIconProvider.icon(for: item.sourceBundleID) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
            }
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
