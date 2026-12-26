import AppKit
import Testing
@testable import Clipossum

final class PasteboardClientTests {
    private let pasteboard = NSPasteboard.withUniqueName()
    private var client: PasteboardClient { PasteboardClient(pasteboard: pasteboard) }

    isolated deinit {
        pasteboard.releaseGlobally()
    }

    @Test func textKeepsItsFormatting() {
        let content = ClipContent(text: "Hallo", rtf: Data("{\\rtf1 Hallo}".utf8))
        client.write(content)
        #expect(client.read() == content)
    }

    @Test func plainTextDropsFormatting() {
        client.write(ClipContent(text: "Hallo", rtf: Data("{\\rtf1 Hallo}".utf8)), plainText: true)
        #expect(client.read() == ClipContent(text: "Hallo"))
    }

    @Test func filesSurviveRoundTrip() {
        let content = ClipContent(fileURLs: [URL(filePath: "/tmp/a b.txt"), URL(filePath: "/tmp/ü.txt")])
        client.write(content)
        #expect(client.read()?.fileURLs.map(\.path) == ["/tmp/a b.txt", "/tmp/ü.txt"])
    }

    @Test(arguments: ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"])
    func confidentialContentIsIgnored(type: String) {
        let item = NSPasteboardItem()
        item.setString("geheim", forType: .string)
        item.setString("", forType: .init(type))
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
        #expect(client.read() == nil)
    }

    @Test func blankTextIsIgnored() {
        client.write(ClipContent(text: " \n\t"))
        #expect(client.read() == nil)
    }
}
