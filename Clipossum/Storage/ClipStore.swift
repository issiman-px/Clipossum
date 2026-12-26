import Foundation

/// Persistent clip history. Being an actor keeps all disk work off the main thread.
actor ClipStore {
    nonisolated private static let itemColumns = """
        id, fingerprint, kind, preview, used_at, pinned, source_id, source_name, bytes, use_count, search
        """

    private let database: Database
    private let vault: KeyVault?
    private var coder: FieldCoder

    /// Pass `nil` to keep the history in memory only.
    init(url: URL?) throws {
        if let url {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
        }
        vault = url.map(KeyVault.init(historyURL:))
        database = try Database(url: url)
        try database.executeScript("""
            PRAGMA auto_vacuum = INCREMENTAL;
            PRAGMA journal_mode = WAL;
            PRAGMA synchronous = NORMAL;
            PRAGMA foreign_keys = ON;
            PRAGMA secure_delete = ON;
            PRAGMA cache_size = -1024;
            PRAGMA temp_store = MEMORY;
            CREATE TABLE IF NOT EXISTS clips (
                id INTEGER PRIMARY KEY,
                fingerprint TEXT NOT NULL UNIQUE,
                kind TEXT NOT NULL,
                preview TEXT NOT NULL,
                search TEXT NOT NULL,
                used_at REAL NOT NULL,
                pinned INTEGER NOT NULL DEFAULT 0,
                source_id TEXT,
                source_name TEXT,
                bytes INTEGER NOT NULL,
                use_count INTEGER NOT NULL DEFAULT 1
            );
            CREATE INDEX IF NOT EXISTS clips_used_at ON clips(used_at DESC);
            CREATE TABLE IF NOT EXISTS contents (
                clip_id INTEGER PRIMARY KEY REFERENCES clips(id) ON DELETE CASCADE,
                text TEXT, rtf BLOB, html BLOB, image BLOB, files TEXT, thumbnail BLOB,
                recognized TEXT
            );
            """)
        try Self.addMissingColumns(to: database)

        // The database version doubles as the marker for an encrypted history.
        let version = try database.query("PRAGMA user_version") { $0.integer(0) }.first ?? 0
        let key = version == 0 ? nil : try vault?.loadKey()
        coder = FieldCoder(cipher: key.map(ContentCipher.init))
    }

    var isEncrypted: Bool { coder.cipher != nil }

    // MARK: - Reading

    /// Pass `appIDs` to get only clips that were copied from these apps.
    func items(
        matching query: String, filter: HistoryFilter, appIDs: Set<SourceApp.ID>? = nil, limit: Int
    ) throws -> [ClipItem] {
        var conditions: [String] = []
        var values: [SQLValue] = []

        switch filter {
        case .all: break
        case .pinned: conditions.append("pinned = 1")
        case .kind(let kind):
            conditions.append("kind = ?")
            values.append(.text(kind.rawValue))
        }

        // SQLite cannot look into encrypted fields, so those are compared after decryption.
        let terms = SearchText.terms(in: query)
        if isEncrypted == false {
            for term in terms {
                conditions.append("instr(search, ?) > 0")
                values.append(.text(term))
            }
            if let appIDs {
                conditions.append("source_id IN (\(appIDs.map { _ in "?" }.joined(separator: ", ")))")
                values += appIDs.map(SQLValue.text)
            }
        }

        let filterClause = conditions.isEmpty ? "" : "WHERE " + conditions.joined(separator: " AND ")
        return try database.query(
            "SELECT \(Self.itemColumns) FROM clips \(filterClause) ORDER BY used_at DESC, id DESC",
            values,
            limit: limit
        ) { row in
            if isEncrypted, let appIDs {
                guard let appID = try sourceID(from: row), appIDs.contains(appID) else { return nil }
            }
            if isEncrypted, terms.isEmpty == false {
                let text = try searchText(from: row)
                guard terms.allSatisfy({ text.contains($0) }) else { return nil }
            }
            return try item(from: row)
        }
    }

    /// All apps with stored clips, sorted by name.
    func sourceApps() throws -> [SourceApp] {
        let rows = try database.query("SELECT \(Self.itemColumns) FROM clips ORDER BY used_at DESC, id DESC") { row in
            try sourceID(from: row).map { id in
                (id: id, name: try coder.text(row, 7, field: "source_name", fingerprint: row.text(1) ?? "") ?? id)
            }
        }
        return Dictionary(grouping: rows, by: \.id)
            .map { id, clips in SourceApp(id: id, name: clips[0].name, clipCount: clips.count) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func content(of id: ClipItem.ID) throws -> ClipContent? {
        try database.query(
            """
            SELECT fingerprint, text, rtf, html, image, files, recognized
            FROM contents JOIN clips ON id = clip_id WHERE clip_id = ?
            """,
            [.integer(id)]
        ) { row in
            let fingerprint = row.text(0) ?? ""
            let files = try coder.text(row, 5, field: "files", fingerprint: fingerprint) ?? ""
            return ClipContent(
                text: try coder.text(row, 1, field: "text", fingerprint: fingerprint),
                rtf: try coder.data(row, 2, field: "rtf", fingerprint: fingerprint),
                html: try coder.data(row, 3, field: "html", fingerprint: fingerprint),
                image: try coder.data(row, 4, field: "image", fingerprint: fingerprint),
                fileURLs: files.split(separator: "\n").compactMap { URL(string: String($0)) },
                recognizedText: try coder.text(row, 6, field: "recognized", fingerprint: fingerprint)
            )
        }.first
    }

    func thumbnail(of id: ClipItem.ID) throws -> Data? {
        try database.query(
            "SELECT fingerprint, thumbnail FROM contents JOIN clips ON id = clip_id WHERE clip_id = ?",
            [.integer(id)]
        ) { try coder.data($0, 1, field: "thumbnail", fingerprint: $0.text(0) ?? "") }.first
    }

    func count() throws -> Int {
        try database.query("SELECT COUNT(*) FROM clips") { Int($0.integer(0)) }.first ?? 0
    }

    // MARK: - Writing

    /// Stores a clip. Known content moves to the top instead of being stored twice.
    @discardableResult
    func save(_ draft: ClipDraft, limit: Int, at date: Date = .now) throws -> ClipItem.ID {
        let id = try database.transaction {
            let id = try upsert(draft, at: date)
            try deleteOverflow(limit: limit)
            return id
        }
        try reclaimSpace()
        return id
    }

    func markUsed(_ id: ClipItem.ID, at date: Date = .now) throws {
        try database.execute(
            "UPDATE clips SET used_at = ?, use_count = use_count + 1 WHERE id = ?",
            [.real(date.timeIntervalSince1970), .integer(id)]
        )
    }

    func setPinned(_ isPinned: Bool, id: ClipItem.ID) throws {
        try database.execute(
            "UPDATE clips SET pinned = ? WHERE id = ?", [.integer(isPinned ? 1 : 0), .integer(id)]
        )
    }

    func trim(to limit: Int) throws {
        try deleteOverflow(limit: limit)
        try reclaimSpace()
    }

    /// Removes everything that was last used before `date`, except pinned clips.
    func deleteUnused(since date: Date) throws {
        try database.execute(
            "DELETE FROM clips WHERE pinned = 0 AND used_at < ?", [.real(date.timeIntervalSince1970)]
        )
        try reclaimSpace()
    }

    func deleteUnpinned() throws {
        try database.execute("DELETE FROM clips WHERE pinned = 0")
        try reclaimSpace()
    }

    func delete(_ id: ClipItem.ID) throws -> DeletedClip? {
        guard let clip = try snapshot(of: id) else { return nil }
        try database.execute("DELETE FROM clips WHERE id = ?", [.integer(id)])
        return clip
    }

    @discardableResult
    func restore(_ clip: DeletedClip) throws -> ClipItem.ID {
        try database.transaction { try insert(clip) }
    }

    // MARK: - Text in images

    /// The newest image that was not examined yet.
    func nextImageWithoutText() throws -> (id: ClipItem.ID, data: Data)? {
        try database.query(
            """
            SELECT id, fingerprint, image FROM clips JOIN contents ON id = clip_id
            WHERE kind = ? AND recognized IS NULL AND image IS NOT NULL ORDER BY used_at DESC LIMIT 1
            """,
            [.text(ClipKind.image.rawValue)]
        ) { row in
            let data = try coder.data(row, 2, field: "image", fingerprint: row.text(1) ?? "")
            return data.map { (id: row.integer(0), data: $0) }
        }.first
    }

    /// Stores the text and makes the image searchable by it.
    func setRecognizedText(_ text: String, for id: ClipItem.ID) throws {
        let row = try database.query(
            "SELECT \(Self.itemColumns) FROM clips WHERE id = ?", [.integer(id)]
        ) { (fingerprint: $0.text(1) ?? "", search: try searchText(from: $0)) }.first
        guard let row else { return }

        let search = "\(row.search)\n\(SearchText.normalize(text))"
        try database.transaction {
            try database.execute("UPDATE contents SET recognized = ? WHERE clip_id = ?", [
                try coder.value(text, field: "recognized", fingerprint: row.fingerprint), .integer(id)
            ])
            try database.execute("UPDATE clips SET search = ? WHERE id = ?", [
                try coder.value(search, field: "search", fingerprint: row.fingerprint), .integer(id)
            ])
        }
    }

    // MARK: - Encryption

    var hasRecoveryCode: Bool { isEncrypted && vault?.hasRecoveryCode == true }

    func createRecoveryCode() throws -> RecoveryCode? {
        guard isEncrypted else { return nil }
        return try vault?.createRecoveryCode()
    }

    /// Rewrites the whole history. The transaction guarantees that it is never half encrypted.
    func setEncrypted(_ shouldEncrypt: Bool) throws {
        guard shouldEncrypt != isEncrypted, let vault else { return }
        let oldCoder = coder
        let newCoder = FieldCoder(cipher: shouldEncrypt ? ContentCipher(masterKey: try vault.createKey()) : nil)

        do {
            try database.transaction {
                let ids = try database.query("SELECT id FROM clips ORDER BY used_at, id") { $0.integer(0) }
                for id in ids {
                    coder = oldCoder
                    guard let clip = try snapshot(of: id) else { continue }
                    try database.execute("DELETE FROM clips WHERE id = ?", [.integer(id)])
                    coder = newCoder
                    try insert(clip)
                }
                try database.executeScript("PRAGMA user_version = \(shouldEncrypt ? 1 : 0)")
            }
        } catch {
            coder = oldCoder
            if shouldEncrypt { try? vault.deleteKey() }
            throw error
        }
        coder = newCoder

        // Removes readable leftovers from the database file and its log.
        try database.executeScript("VACUUM; PRAGMA wal_checkpoint(TRUNCATE);")
        if shouldEncrypt == false { try vault.deleteKey() }
    }

    /// Gives cached database pages back to the system.
    func releaseMemory() throws {
        try database.executeScript("PRAGMA shrink_memory")
    }

    // MARK: - Helpers

    /// Histories created by early versions lack this column.
    private static func addMissingColumns(to database: Database) throws {
        let columns = try database.query("SELECT name FROM pragma_table_info('contents')") { $0.text(0) }
        if columns.contains("recognized") == false {
            try database.executeScript("ALTER TABLE contents ADD COLUMN recognized TEXT")
        }
    }

    private func snapshot(of id: ClipItem.ID) throws -> DeletedClip? {
        guard let content = try content(of: id) else { return nil }
        let thumbnail = try thumbnail(of: id)
        return try database.query(
            "SELECT \(Self.itemColumns) FROM clips WHERE id = ?", [.integer(id)]
        ) { row in
            let item = try item(from: row)
            return DeletedClip(
                draft: ClipDraft(
                    kind: item.kind,
                    content: content,
                    preview: item.preview,
                    searchText: try searchText(from: row),
                    thumbnail: thumbnail,
                    source: ClipSource(bundleID: item.sourceBundleID, name: item.sourceName)
                ),
                lastUsedAt: item.lastUsedAt,
                isPinned: item.isPinned,
                useCount: item.useCount
            )
        }.first
    }

    @discardableResult
    private func insert(_ clip: DeletedClip) throws -> ClipItem.ID {
        let id = try upsert(clip.draft, at: clip.lastUsedAt)
        try database.execute(
            "UPDATE clips SET pinned = ?, use_count = ? WHERE id = ?",
            [.integer(clip.isPinned ? 1 : 0), .integer(Int64(clip.useCount)), .integer(id)]
        )
        return id
    }

    private func upsert(_ draft: ClipDraft, at date: Date) throws -> ClipItem.ID {
        let fingerprint = coder.fingerprint(of: draft.content)
        let ids = try database.query(
            """
            INSERT INTO clips (fingerprint, kind, preview, search, used_at, source_id, source_name, bytes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(fingerprint) DO UPDATE SET
                used_at = excluded.used_at,
                source_id = excluded.source_id,
                source_name = excluded.source_name,
                bytes = excluded.bytes,
                use_count = use_count + 1
            RETURNING id
            """,
            [
                .text(fingerprint),
                .text(draft.kind.rawValue),
                try coder.value(draft.preview, field: "preview", fingerprint: fingerprint),
                try coder.value(draft.searchText, field: "search", fingerprint: fingerprint),
                .real(date.timeIntervalSince1970),
                try coder.value(draft.source.bundleID, field: "source_id", fingerprint: fingerprint),
                try coder.value(draft.source.name, field: "source_name", fingerprint: fingerprint),
                .integer(Int64(draft.content.byteCount))
            ]
        ) { $0.integer(0) }
        guard let id = ids.first else {
            throw DatabaseError(code: 0, message: String(localized: "The clip could not be saved."))
        }

        let files = draft.content.fileURLs.isEmpty
            ? nil : draft.content.fileURLs.map(\.absoluteString).joined(separator: "\n")
        try database.execute(
            """
            INSERT OR REPLACE INTO contents (clip_id, text, rtf, html, image, files, thumbnail, recognized)
            VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7,
                COALESCE(?8, (SELECT recognized FROM contents WHERE clip_id = ?1)))
            """,
            [
                .integer(id),
                try coder.value(draft.content.text, field: "text", fingerprint: fingerprint),
                try coder.value(draft.content.rtf, field: "rtf", fingerprint: fingerprint),
                try coder.value(draft.content.html, field: "html", fingerprint: fingerprint),
                try coder.value(draft.content.image, field: "image", fingerprint: fingerprint),
                try coder.value(files, field: "files", fingerprint: fingerprint),
                try coder.value(draft.thumbnail, field: "thumbnail", fingerprint: fingerprint),
                try coder.value(draft.content.recognizedText, field: "recognized", fingerprint: fingerprint)
            ]
        )
        return id
    }

    /// Pinned clips never count towards the limit.
    private func deleteOverflow(limit: Int) throws {
        try database.execute(
            """
            DELETE FROM clips WHERE id IN (
                SELECT id FROM clips WHERE pinned = 0 ORDER BY used_at DESC, id DESC LIMIT -1 OFFSET ?
            )
            """,
            [.integer(Int64(limit))]
        )
    }

    private func reclaimSpace() throws {
        try database.execute("PRAGMA incremental_vacuum")
    }

    private func searchText(from row: SQLRow) throws -> String {
        try coder.text(row, 10, field: "search", fingerprint: row.text(1) ?? "") ?? ""
    }

    private func sourceID(from row: SQLRow) throws -> SourceApp.ID? {
        try coder.text(row, 6, field: "source_id", fingerprint: row.text(1) ?? "")
    }

    private func item(from row: SQLRow) throws -> ClipItem {
        let fingerprint = row.text(1) ?? ""
        return ClipItem(
            id: row.integer(0),
            kind: row.text(2).flatMap(ClipKind.init) ?? .text,
            preview: try coder.text(row, 3, field: "preview", fingerprint: fingerprint) ?? "",
            lastUsedAt: Date(timeIntervalSince1970: row.real(4)),
            isPinned: row.integer(5) != 0,
            sourceBundleID: try coder.text(row, 6, field: "source_id", fingerprint: fingerprint),
            sourceName: try coder.text(row, 7, field: "source_name", fingerprint: fingerprint),
            byteCount: Int(row.integer(8)),
            useCount: Int(row.integer(9))
        )
    }
}
