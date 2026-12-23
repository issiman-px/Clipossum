// Draws the app icon. Usage: swift Scripts/MakeIcon.swift <AppIcon.appiconset>
import AppKit

let folder = URL(filePath: CommandLine.arguments[1])

func draw(pixels: Int) -> Data? {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let scale = Double(pixels) / 1024
    NSGraphicsContext.current?.cgContext.scaleBy(x: scale, y: scale)

    func rounded(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double) -> NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: radius, yRadius: radius)
    }

    let base = rounded(100, 100, 824, 824, 186)
    NSGradient(
        starting: NSColor(srgbRed: 0.36, green: 0.42, blue: 1.0, alpha: 1),
        ending: NSColor(srgbRed: 0.10, green: 0.09, blue: 0.36, alpha: 1)
    )?.draw(in: base, angle: -70)

    // Two cards behind the front one stand for the history.
    NSColor.white.withAlphaComponent(0.22).setFill()
    rounded(332, 560, 360, 200, 48).fill()
    NSColor.white.withAlphaComponent(0.45).setFill()
    rounded(296, 480, 432, 220, 54).fill()
    NSColor.white.setFill()
    rounded(256, 248, 512, 384, 64).fill()

    NSColor(srgbRed: 0.27, green: 0.30, blue: 0.86, alpha: 1).setFill()
    rounded(324, 506, 376, 44, 22).fill()
    NSColor(srgbRed: 0.27, green: 0.30, blue: 0.86, alpha: 0.45).setFill()
    rounded(324, 418, 304, 44, 22).fill()
    rounded(324, 330, 216, 44, 22).fill()

    // The notch.
    NSColor.black.setFill()
    rounded(392, 800, 240, 70, 35).fill()
    return bitmap.representation(using: .png, properties: [:])
}

var images: [[String: String]] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(size)@\(scale)x.png"
        try draw(pixels: size * scale)?.write(to: folder.appending(path: name))
        images.append(["filename": name, "idiom": "mac", "scale": "\(scale)x", "size": "\(size)x\(size)"])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: folder.appending(path: "Contents.json"))
