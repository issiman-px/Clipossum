import Foundation

/// Reads CSS-style colour values such as `#FF8800`, `#F80` or `rgb(255, 136, 0)`.
nonisolated enum ColorParser {
    struct Components: Equatable, Sendable {
        let red: Double
        let green: Double
        let blue: Double
        let opacity: Double
    }

    static func components(from text: String) -> Components? {
        guard text.count <= 40 else { return nil }
        return hexComponents(from: text) ?? rgbComponents(from: text)
    }

    private static func hexComponents(from text: String) -> Components? {
        guard text.hasPrefix("#") else { return nil }
        var digits = String(text.dropFirst())
        guard digits.allSatisfy(\.isHexDigit) else { return nil }

        if digits.count == 3 || digits.count == 4 {
            digits = digits.map { "\($0)\($0)" }.joined()
        }
        if digits.count == 6 { digits += "FF" }
        guard digits.count == 8, let value = UInt32(digits, radix: 16) else { return nil }

        func channel(_ shift: UInt32) -> Double { Double((value >> shift) & 0xFF) / 255 }
        return Components(red: channel(24), green: channel(16), blue: channel(8), opacity: channel(0))
    }

    private static func rgbComponents(from text: String) -> Components? {
        let pattern = /rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(?:,\s*([01]?(?:\.\d+)?)\s*)?\)/
        guard let match = text.lowercased().wholeMatch(of: pattern),
              let red = Double(match.1), let green = Double(match.2), let blue = Double(match.3),
              max(red, green, blue) <= 255 else { return nil }

        let opacity = match.4.flatMap { Double($0) } ?? 1
        guard opacity <= 1 else { return nil }
        return Components(red: red / 255, green: green / 255, blue: blue / 255, opacity: opacity)
    }
}
