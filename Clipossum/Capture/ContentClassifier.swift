import Foundation

/// Decides whether copied text is a link, a colour, code or plain text.
nonisolated enum ContentClassifier {
    static func kind(of text: String) -> ClipKind {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if ColorParser.components(from: trimmed) != nil { return .color }
        if isLink(trimmed) { return .link }
        if looksLikeCode(trimmed) { return .code }
        return .text
    }

    private static func isLink(_ text: String) -> Bool {
        guard text.count < 4096,
              text.contains(where: \.isWhitespace) == false,
              let components = URLComponents(string: text),
              let scheme = components.scheme?.lowercased() else { return false }

        return switch scheme {
        case "http", "https", "ftp": components.host?.isEmpty == false
        case "mailto": components.path.contains("@")
        default: false
        }
    }

    /// Requires two independent signals, so ordinary prose is not mistaken for code.
    private static func looksLikeCode(_ text: String) -> Bool {
        let sample = String(text.prefix(4000))
        let lines = sample.split(whereSeparator: \.isNewline)
        var score = 0

        let keywords = /(?m)^\s*(import |from \w+ import|func |def |class |struct |enum |let |var |const |function |return |public |private |static |if \(|for \(|while \(|#include|SELECT |<\?php|<!DOCTYPE)/
        if sample.contains(keywords) { score += 1 }

        let operators = /=>|->|===|!==|&&|\|\||\w+\([^)]*\)\s*[{;]|<\/\w+>|\w+\s*[+\-*]?=\s*\S+;?/
        if sample.contains(operators) { score += 1 }

        let codeEndings = lines.count { line in
            guard let last = line.last(where: { $0.isWhitespace == false }) else { return false }
            return "{};".contains(last)
        }
        if codeEndings > 0, codeEndings * 4 >= lines.count { score += 1 }

        if sample.hasPrefix("{") && sample.contains(/"\w+"\s*:/) { score += 2 }
        return score >= 2
    }
}
