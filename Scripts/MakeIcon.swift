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

    func fill(_ path: NSBezierPath, _ red: Double, _ green: Double, _ blue: Double) {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: 1).setFill()
        path.fill()
    }
    func circle(_ x: Double, _ y: Double, _ radius: Double) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    // Ears and head of the opossum.
    for x in [318.0, 706.0] {
        fill(circle(x, 726, 92), 0.16, 0.15, 0.27)
        fill(circle(x, 718, 52), 1.0, 0.62, 0.70)
    }
    fill(NSBezierPath(ovalIn: NSRect(x: 262, y: 330, width: 500, height: 440)), 0.67, 0.69, 0.80)

    // The bright face narrows towards the nose.
    let face = NSBezierPath()
    face.move(to: NSPoint(x: 512, y: 664))
    face.curve(to: NSPoint(x: 296, y: 590), controlPoint1: NSPoint(x: 470, y: 770), controlPoint2: NSPoint(x: 296, y: 740))
    face.curve(to: NSPoint(x: 512, y: 372), controlPoint1: NSPoint(x: 296, y: 480), controlPoint2: NSPoint(x: 430, y: 372))
    face.curve(to: NSPoint(x: 728, y: 590), controlPoint1: NSPoint(x: 594, y: 372), controlPoint2: NSPoint(x: 728, y: 480))
    face.curve(to: NSPoint(x: 512, y: 664), controlPoint1: NSPoint(x: 728, y: 740), controlPoint2: NSPoint(x: 554, y: 770))
    fill(face, 1, 1, 1)

    for x in [412.0, 612.0] {
        fill(circle(x, 590, 42), 0.10, 0.09, 0.20)
        fill(circle(x + 13, 605, 13), 1, 1, 1)
    }
    fill(NSBezierPath(ovalIn: NSRect(x: 470, y: 452, width: 84, height: 62)), 1.0, 0.50, 0.62)

    // It looks over a clip and holds on to its edge.
    fill(rounded(224, 184, 576, 236, 56), 1, 1, 1)
    fill(rounded(300, 296, 424, 40, 20), 0.27, 0.30, 0.86)
    fill(rounded(300, 226, 280, 40, 20), 0.68, 0.69, 0.95)
    for x in [286.0, 658.0] {
        for finger in 0..<3 { fill(rounded(x + Double(finger) * 28, 376, 24, 68, 12), 1.0, 0.62, 0.70) }
    }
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
