import Foundation

/// Splits a query like "@safari invoice" into the text and the apps to look in.
nonisolated struct HistorySearch: Equatable, Sendable {
    let text: String
    /// `nil` searches the clips of all apps.
    let appIDs: Set<SourceApp.ID>?

    /// Words after an @ that match no app are searched as text, so "@State" still finds code.
    init(query: String, selectedApp: SourceApp.ID?, apps: [SourceApp]) {
        var words: [Substring] = []
        var appIDs = selectedApp.map { Set([$0]) }

        for word in query.split(whereSeparator: \.isWhitespace) {
            let matches = Self.apps(named: word, in: apps)
            if matches.isEmpty {
                words.append(word)
            } else {
                appIDs = appIDs?.intersection(matches) ?? matches
            }
        }
        text = words.joined(separator: " ")
        self.appIDs = appIDs
    }

    private static func apps(named word: Substring, in apps: [SourceApp]) -> Set<SourceApp.ID> {
        guard word.first == "@" else { return [] }
        let name = SearchText.normalize(String(word.dropFirst()))
        return Set(apps.filter { SearchText.normalize($0.name).contains(name) }.map(\.id))
    }
}
