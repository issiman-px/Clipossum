import Foundation

nonisolated struct DatabaseError: LocalizedError, Equatable {
    let code: Int32
    let message: String

    var errorDescription: String? { String(localized: "Database error \(Int(code)): \(message)") }
}
