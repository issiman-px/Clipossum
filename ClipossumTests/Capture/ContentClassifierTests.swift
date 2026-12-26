import Testing
@testable import Clipossum

struct ContentClassifierTests {
    @Test(arguments: ["https://apple.com", "  http://a.de/pfad?x=1\n", "mailto:max@example.com"])
    func recognisesLinks(text: String) {
        #expect(ContentClassifier.kind(of: text) == .link)
    }

    @Test(arguments: ["#FF8800", "#f80", "#11223344", "rgb(255, 136, 0)", "rgba(0,0,0,0.5)"])
    func recognisesColors(text: String) {
        #expect(ContentClassifier.kind(of: text) == .color)
    }

    @Test(arguments: [
        "func hello() {\n    print(\"Hi\")\n}",
        "const a = 1;\nconst b = () => a;",
        "{\"name\": \"Max\", \"age\": 3}",
        "import os\nx = 5"
    ])
    func recognisesCode(text: String) {
        #expect(ContentClassifier.kind(of: text) == .code)
    }

    @Test(arguments: [
        "Hallo Welt",
        "Siehe https://apple.com für mehr",
        "#Hashtag",
        "Lass uns morgen treffen; ich bringe Kuchen mit.",
        "rgb(300, 0, 0)",
        "https://"
    ])
    func treatsEverythingElseAsText(text: String) {
        #expect(ContentClassifier.kind(of: text) == .text)
    }
}
