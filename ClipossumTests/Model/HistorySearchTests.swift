import Testing
@testable import Clipossum

struct HistorySearchTests {
    private let apps = [
        SourceApp(id: "safari", name: "Safari", clipCount: 1),
        SourceApp(id: "notes", name: "Notizen", clipCount: 1),
        SourceApp(id: "books", name: "Bücher", clipCount: 1)
    ]

    private func search(_ query: String, selectedApp: String? = nil) -> HistorySearch {
        HistorySearch(query: query, selectedApp: selectedApp, apps: apps)
    }

    @Test(arguments: ["@saf rechnung", "rechnung @SAFARI", "  @safari   rechnung "])
    func atSignFindsApp(query: String) {
        #expect(search(query).appIDs == ["safari"])
        #expect(search(query).text == "rechnung")
    }

    @Test func accentsAreIgnored() {
        #expect(search("@bucher").appIDs == ["books"])
    }

    @Test(arguments: ["@State", "@", "name@safari"])
    func otherWordsStayText(query: String) {
        #expect(search(query).appIDs == nil)
        #expect(search(query).text == query)
    }

    @Test func selectedAppLimitsSearch() {
        #expect(search("text", selectedApp: "notes").appIDs == ["notes"])
        #expect(search("@safari", selectedApp: "notes").appIDs == [])
    }
}
