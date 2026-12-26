import SwiftUI

extension Color {
    /// Creates a colour from copied text such as `#FF8800`.
    init?(clipText: String) {
        guard let parts = ColorParser.components(from: clipText) else { return nil }
        self.init(.sRGB, red: parts.red, green: parts.green, blue: parts.blue, opacity: parts.opacity)
    }
}
