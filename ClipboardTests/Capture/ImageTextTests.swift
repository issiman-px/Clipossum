import AppKit
import Testing
@testable import Clipboard

final class ImageTextTests {
    private let suite = "tests-\(UUID().uuidString)"
    private let store: ClipStore
    private let settings: AppSettings

    init() throws {
        store = try ClipStore(url: nil)
        settings = AppSettings(defaults: try #require(UserDefaults(suiteName: suite)))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    /// Draws black text on white, like a screenshot.
    private func image(showing text: String) throws -> Data {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 900, pixelsHigh: 160, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill()
        CGRect(x: 0, y: 0, width: 900, height: 160).fill()
        text.draw(at: CGPoint(x: 30, y: 50), withAttributes: [
            .font: NSFont.systemFont(ofSize: 48), .foregroundColor: NSColor.black
        ])
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }

    @discardableResult
    private func save(_ image: Data) async throws -> ClipItem.ID {
        let draft = try #require(await ClipAnalyzer.draft(from: ClipContent(image: image), source: ClipSource()))
        return try await store.save(draft, limit: 100)
    }

    private func matches(_ query: String) async throws -> Int {
        try await store.items(matching: query, filter: .all, limit: 10).count
    }

    @Test func helperProcessReadsText() async throws {
        let text = try await TextRecognizer.text(in: image(showing: "Invoice Number 48213"))
        #expect(text.contains("Invoice Number 48213"))
    }

    @Test func helperSurvivesBrokenImage() async throws {
        #expect(try await TextRecognizer.text(in: Data([1, 2, 3])).isEmpty)
    }

    @Test func imagesBecomeSearchable() async throws {
        let id = try await save(image(showing: "a"))
        try await save(image(showing: "b"))
        let indexer = ImageTextIndexer(store: store, settings: settings) { _ in "Größe der Rechnung" }
        #expect(try await matches("rechnung") == 0)

        await indexer.update()?.value
        #expect(try await matches("große rechnung") == 2)
        #expect(try await store.content(of: id)?.recognizedText == "Größe der Rechnung")
        #expect(try await store.nextImageWithoutText() == nil)
    }

    @Test func eachImageIsReadOnlyOnce() async throws {
        let picture = try image(showing: "a")
        var readCount = 0
        let indexer = ImageTextIndexer(store: store, settings: settings) { _ in
            readCount += 1
            return "gelesen"
        }
        for _ in 1...2 {
            try await save(picture)
            await indexer.update()?.value
        }
        #expect(readCount == 1)
        #expect(try await matches("gelesen") == 1)
    }

    @Test func nothingIsReadWhenTurnedOff() async throws {
        settings.recognizesImageText = false
        try await save(image(showing: "a"))
        let indexer = ImageTextIndexer(store: store, settings: settings) { _ in "gelesen" }
        #expect(indexer.update() == nil)
        #expect(try await store.nextImageWithoutText() != nil)
    }

    @Test func deletedImageKeepsTextWhenRestored() async throws {
        let id = try await save(image(showing: "a"))
        try await store.setRecognizedText("Quittung", for: id)
        try await store.restore(#require(await store.delete(id)))
        #expect(try await matches("quittung") == 1)
        #expect(try await store.nextImageWithoutText() == nil)
    }

    @Test func plainTextOfImageIsItsText() throws {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let content = ClipContent(image: Data([1]), recognizedText: "Text im Bild")
        PasteboardClient(pasteboard: pasteboard).write(content, plainText: true)
        #expect(pasteboard.string(forType: .string) == "Text im Bild")
        #expect(pasteboard.data(forType: .png) == nil)
    }
}
