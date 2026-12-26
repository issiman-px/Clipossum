import SwiftUI

struct ImagePreview: View {
    let data: Data
    /// Text that was found inside the image.
    let text: String?

    @State private var image: CGImage?

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if let image {
                    Image(image, scale: 2, label: Text("Preview of the copied image"))
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 10))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(Design.padding)

            if let text, text.isEmpty == false {
                Divider()
                ScrollView {
                    Text(text)
                        .font(.callout)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Design.padding)
                }
                .frame(maxHeight: 110)
                .accessibilityLabel("Text in the image")
            }
        }
        .task { image = await ImageCoder.preview(of: data, maxPixelSize: 960) }
    }
}
