import Foundation

/// Converts fields to and from their stored form: readable, or encrypted if there is a cipher.
nonisolated struct FieldCoder {
    let cipher: ContentCipher?

    func fingerprint(of content: ClipContent) -> String {
        cipher?.fingerprint(content.fingerprint) ?? content.fingerprint
    }

    func value(_ text: String?, field: String, fingerprint: String) throws -> SQLValue {
        guard let text else { return .null }
        guard let cipher else { return .text(text) }
        return .blob(try cipher.seal(Data(text.utf8), context: "\(field).\(fingerprint)"))
    }

    func value(_ data: Data?, field: String, fingerprint: String) throws -> SQLValue {
        guard let data else { return .null }
        guard let cipher else { return .blob(data) }
        return .blob(try cipher.seal(data, context: "\(field).\(fingerprint)"))
    }

    func text(_ row: SQLRow, _ column: Int32, field: String, fingerprint: String) throws -> String? {
        guard cipher != nil else { return row.text(column) }
        return try data(row, column, field: field, fingerprint: fingerprint).map { String(decoding: $0, as: UTF8.self) }
    }

    func data(_ row: SQLRow, _ column: Int32, field: String, fingerprint: String) throws -> Data? {
        guard let data = row.blob(column) else { return nil }
        return try cipher?.open(data, context: "\(field).\(fingerprint)") ?? data
    }
}
