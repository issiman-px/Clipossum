import Foundation

nonisolated enum HistoryFilter: Hashable, CaseIterable, Sendable {
    case all, pinned, kind(ClipKind)

    static let allCases: [HistoryFilter] = [.all, .pinned] + ClipKind.allCases.map(HistoryFilter.kind)

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .pinned: String(localized: "Pinned")
        case .kind(.text): String(localized: "Text")
        case .kind(.link): String(localized: "Links")
        case .kind(.code): String(localized: "Code")
        case .kind(.color): String(localized: "Colors")
        case .kind(.image): String(localized: "Images")
        case .kind(.file): String(localized: "Files")
        }
    }

    /// Steps through all filters and wraps around at both ends.
    func advanced(by offset: Int) -> HistoryFilter {
        let cases = Self.allCases
        let index = cases.firstIndex(of: self) ?? 0
        return cases[(index + offset + cases.count) % cases.count]
    }
}
