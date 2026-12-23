import Foundation
import SQLite3

/// Minimal SQLite wrapper. Not thread-safe by itself; `ClipStore` serialises all access.
nonisolated final class Database {
    private let handle: OpaquePointer
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// Pass `nil` for an in-memory database.
    init(url: URL?) throws {
        var handle: OpaquePointer?
        let path = url?.path(percentEncoded: false) ?? ":memory:"
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_NOMUTEX
        let status = sqlite3_open_v2(path, &handle, flags, nil)
        guard status == SQLITE_OK, let handle else {
            sqlite3_close_v2(handle)
            throw DatabaseError(code: status, message: String(localized: "The history could not be opened."))
        }
        self.handle = handle
    }

    deinit {
        sqlite3_close_v2(handle)
    }

    var lastInsertedID: Int64 { sqlite3_last_insert_rowid(handle) }

    func executeScript(_ sql: String) throws {
        try check(sqlite3_exec(handle, sql, nil, nil, nil))
    }

    func execute(_ sql: String, _ values: [SQLValue] = []) throws {
        _ = try query(sql, values) { _ in }
    }

    /// Rows for which `map` returns `nil` are skipped. Reading stops as soon as `limit` is reached.
    func query<Result>(
        _ sql: String,
        _ values: [SQLValue] = [],
        limit: Int = .max,
        map: (SQLRow) throws -> Result?
    ) throws -> [Result] {
        var statement: OpaquePointer?
        try check(sqlite3_prepare_v2(handle, sql, -1, &statement, nil))
        guard let statement else { return [] }
        defer { sqlite3_finalize(statement) }

        for (index, value) in values.enumerated() {
            try bind(value, at: Int32(index + 1), in: statement)
        }

        var results: [Result] = []
        while results.count < limit {
            let status = sqlite3_step(statement)
            if status == SQLITE_DONE { break }
            guard status == SQLITE_ROW else { throw currentError(status) }
            if let result = try map(SQLRow(statement: statement)) { results.append(result) }
        }
        return results
    }

    func transaction<Result>(_ work: () throws -> Result) throws -> Result {
        try executeScript("BEGIN IMMEDIATE")
        do {
            let result = try work()
            try executeScript("COMMIT")
            return result
        } catch {
            try? executeScript("ROLLBACK")
            throw error
        }
    }

    private func bind(_ value: SQLValue, at index: Int32, in statement: OpaquePointer) throws {
        let status = switch value {
        case .integer(let number): sqlite3_bind_int64(statement, index, number)
        case .real(let number): sqlite3_bind_double(statement, index, number)
        case .text(let text): sqlite3_bind_text(statement, index, text, Int32(text.utf8.count), Self.transient)
        case .blob(let data): data.withUnsafeBytes { bytes in
            sqlite3_bind_blob(statement, index, bytes.baseAddress, Int32(bytes.count), Self.transient)
        }
        case .null: sqlite3_bind_null(statement, index)
        }
        try check(status)
    }

    private func check(_ status: Int32) throws {
        guard status == SQLITE_OK else { throw currentError(status) }
    }

    private func currentError(_ status: Int32) -> DatabaseError {
        DatabaseError(code: status, message: String(cString: sqlite3_errmsg(handle)))
    }
}
