import Foundation

nonisolated enum SQLValue: Sendable {
    case integer(Int64)
    case real(Double)
    case text(String)
    case blob(Data)
    case null

    static func optional(_ text: String?) -> SQLValue { text.map(SQLValue.text) ?? .null }
    static func optional(_ data: Data?) -> SQLValue { data.map(SQLValue.blob) ?? .null }
}
