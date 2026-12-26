import SwiftUI

struct NotchContent: View {
    let message: NotchMessage
    let topHeight: Double

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if let appIcon = message.appIcon {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 20, height: 20)
                }
                Spacer()
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            .frame(height: topHeight)

            HStack(spacing: Design.spacing) {
                if let thumbnail = message.thumbnail {
                    Image(decorative: thumbnail, scale: 2)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 24, height: 24)
                        .clipShape(.rect(cornerRadius: 5))
                } else if message.kind == .color, let color = Color(clipText: message.text) {
                    color
                        .frame(width: 18, height: 18)
                        .clipShape(.circle)
                } else {
                    Image(systemName: message.kind.symbolName)
                        .foregroundStyle(.secondary)
                }
                Text(message.text)
                    .lineLimit(1)
            }
            .font(.callout)
            .frame(maxHeight: .infinity)
            .padding(.bottom, 6)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 26)
    }
}
