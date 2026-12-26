import AppKit
import Testing
@testable import Clipossum

struct ClipAnalyzerTests {
    private let source = ClipSource(bundleID: "com.example.app", name: "Beispiel")

    @Test func previewIsOneShortLine() async throws {
        let text = "Erste\n\n  Zeile " + String(repeating: "x", count: 1000)
        let draft = try #require(await ClipAnalyzer.draft(from: ClipContent(text: text), source: source))
        #expect(draft.preview.hasPrefix("Erste Zeile x"))
        #expect(draft.preview.count == 200)
        #expect(draft.content.text == text)
    }

    @Test func tiffIsStoredAsPNGWithThumbnail() async throws {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 300, pixelsHigh: 200, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        let tiff = try #require(bitmap.tiffRepresentation)
        let draft = try #require(await ClipAnalyzer.draft(from: ClipContent(image: tiff), source: source))

        #expect(draft.kind == .image)
        #expect(draft.preview.contains("300 × 200"))
        #expect(draft.content.image?.starts(with: [0x89, 0x50, 0x4E, 0x47]) == true)
        #expect(draft.thumbnail != nil)
    }

    @Test func brokenImageIsRejected() async {
        let draft = await ClipAnalyzer.draft(from: ClipContent(image: Data([1, 2, 3])), source: source)
        #expect(draft == nil)
    }
}
