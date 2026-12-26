import AppKit

/// Looks up app icons and keeps only a handful of them in memory.
enum AppIconProvider {
    private static let cache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 24
        return cache
    }()

    static func icon(for bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        if let cached = cache.object(forKey: bundleID as NSString) { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = smallCopy(of: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
        cache.setObject(icon, forKey: bundleID as NSString)
        return icon
    }

    /// Menus ignore SwiftUI frames, so the image itself needs the right size.
    static func icon(for bundleID: String?, size: Double) -> NSImage? {
        let icon = icon(for: bundleID)?.copy() as? NSImage
        icon?.size = CGSize(width: size, height: size)
        return icon
    }

    static func clearCache() { cache.removeAllObjects() }

    /// System icons contain versions of up to 1024 pixels. The app never shows more than 22 points.
    private static func smallCopy(of icon: NSImage) -> NSImage {
        let pixels = 48
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return icon }

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        icon.draw(in: CGRect(x: 0, y: 0, width: pixels, height: pixels))

        let copy = NSImage(size: CGSize(width: pixels / 2, height: pixels / 2))
        copy.addRepresentation(bitmap)
        return copy
    }

    static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return url.deletingPathExtension().lastPathComponent
    }
}
