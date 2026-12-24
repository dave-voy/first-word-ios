import Foundation
import SQLite3

private let SQLITE_TRANSIENT_VALUE = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

public struct BibleTranslationInfo: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let code: String
    public let name: String
    public let language: String
    public let licenseName: String
    public let licenseDetails: String
    public let sourceUrl: String
    public let verseCount: Int
    public let isBundled: Bool
    public let isInstalled: Bool
}

public struct BibleVerseRecord: Sendable, Hashable, Identifiable {
    public let translationId: String
    public let bookNumber: Int
    public let chapterNumber: Int
    public let verseNumber: Int
    public let text: String

    public var id: String { "\(translationId):\(bookNumber):\(chapterNumber):\(verseNumber)" }
}

public struct BibleChapterSection: Sendable, Hashable, Identifiable {
    public let chapterNumber: Int
    public let verses: [BibleVerseRecord]

    public var id: Int { chapterNumber }
}

public struct BibleSearchHit: Sendable, Hashable, Identifiable {
    public let bookNumber: Int
    public let bookName: String
    public let chapterNumber: Int
    public let verseNumber: Int
    public let text: String

    public var id: String { "\(bookNumber):\(chapterNumber):\(verseNumber)" }
    public var referenceLabel: String { "\(bookName) \(chapterNumber):\(verseNumber)" }
}

public enum BibleDatabaseError: Error, LocalizedError {
    case seedNotFound
    case sqliteFailure(String)
    case invalidTranslationPayload(String)

    public var errorDescription: String? {
        switch self {
        case .seedNotFound:
            return "Bundled FirstWordBible.sqlite was not found in app resources."
        case .sqliteFailure(let msg):
            return "SQLite error: \(msg)"
        case .invalidTranslationPayload(let msg):
            return msg
        }
    }
}

public actor BibleDatabase {
    public static let shared = BibleDatabase()

    private var seedHandle: OpaquePointer?
    private var extraHandle: OpaquePointer?

    private init() {}

    private func openSeedIfNeeded() throws -> OpaquePointer {
        if let handle = seedHandle { return handle }
        let bundles = [Bundle.main, Bundle(for: BundleFinder.self)]
        var foundURL: URL?
        for bundle in bundles {
            if let url = bundle.url(forResource: "FirstWordBible", withExtension: "sqlite") {
                foundURL = url
                break
            }
        }
        guard let url = foundURL else {
            throw BibleDatabaseError.seedNotFound
        }
        var db: OpaquePointer?
        let rc = sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil)
        guard rc == SQLITE_OK, let opened = db else {
            let err = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "open failed"
            if let db { sqlite3_close(db) }
            throw BibleDatabaseError.sqliteFailure(err)
        }
        seedHandle = opened
        return opened
    }

    private func openExtraIfNeeded() throws -> OpaquePointer {
        if let handle = extraHandle { return handle }
        let url = AppGroupPaths.extraTranslationsDatabaseURL()
        var db: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let rc = sqlite3_open_v2(url.path, &db, flags, nil)
        guard rc == SQLITE_OK, let opened = db else {
            let err = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "open extra failed"
            if let db { sqlite3_close(db) }
            throw BibleDatabaseError.sqliteFailure(err)
        }
        try exec(opened, sql: """
        PRAGMA journal_mode = WAL;
        CREATE TABLE IF NOT EXISTS translations (
            id TEXT PRIMARY KEY NOT NULL,
            code TEXT NOT NULL,
            name TEXT NOT NULL,
            language TEXT NOT NULL,
            license_name TEXT NOT NULL,
            license_details TEXT NOT NULL,
            source_url TEXT NOT NULL,
            verse_count INTEGER NOT NULL
        );
        CREATE TABLE IF NOT EXISTS chapters (
            translation_id TEXT NOT NULL,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            verse_count INTEGER NOT NULL,
            word_count INTEGER NOT NULL,
            PRIMARY KEY (translation_id, book_number, chapter_number)
        );
        CREATE TABLE IF NOT EXISTS verses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            translation_id TEXT NOT NULL,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            verse_number INTEGER NOT NULL,
            verse_text TEXT NOT NULL
        );
        CREATE UNIQUE INDEX IF NOT EXISTS idx_extra_verses_lookup
            ON verses (translation_id, book_number, chapter_number, verse_number);
        """)
        extraHandle = opened
        return opened
    }

    private func isBundledTranslation(_ translationId: String) throws -> Bool {
        let seed = try openSeedIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(seed, "SELECT 1 FROM translations WHERE id = ? LIMIT 1", -1, &stmt, nil) == SQLITE_OK else {
            return false
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, translationId, -1, SQLITE_TRANSIENT_VALUE)
        return sqlite3_step(stmt) == SQLITE_ROW
    }

    private func connection(for translationId: String) throws -> OpaquePointer {
        if try isBundledTranslation(translationId) {
            return try openSeedIfNeeded()
        }
        let extra = try openExtraIfNeeded()
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(extra, "SELECT 1 FROM translations WHERE id = ? LIMIT 1", -1, &stmt, nil) == SQLITE_OK {
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, translationId, -1, SQLITE_TRANSIENT_VALUE)
            if sqlite3_step(stmt) == SQLITE_ROW {
                return extra
            }
        }
        return try openSeedIfNeeded()
    }

    public func listInstalledTranslations() throws -> [BibleTranslationInfo] {
        var results: [BibleTranslationInfo] = []
        let seed = try openSeedIfNeeded()
        results.append(contentsOf: try readTranslations(from: seed, bundled: true))
        if FileManager.default.fileExists(atPath: AppGroupPaths.extraTranslationsDatabaseURL().path) {
            let extra = try openExtraIfNeeded()
            results.append(contentsOf: try readTranslations(from: extra, bundled: false))
        }
        return results
    }

    private func readTranslations(from db: OpaquePointer, bundled: Bool) throws -> [BibleTranslationInfo] {
        var stmt: OpaquePointer?
        let sql = "SELECT id, code, name, language, license_name, license_details, source_url, verse_count FROM translations ORDER BY id"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        var list: [BibleTranslationInfo] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            list.append(
                BibleTranslationInfo(
                    id: colString(stmt, 0),
                    code: colString(stmt, 1),
                    name: colString(stmt, 2),
                    language: colString(stmt, 3),
                    licenseName: colString(stmt, 4),
                    licenseDetails: colString(stmt, 5),
                    sourceUrl: colString(stmt, 6),
                    verseCount: Int(sqlite3_column_int(stmt, 7)),
                    isBundled: bundled,
                    isInstalled: true
                )
            )
        }
        return list
    }

    public func chapterVerses(
        translationId: String,
        bookNumber: Int,
        chapterNumber: Int
    ) throws -> [BibleVerseRecord] {
        let db = try connection(for: translationId)
        let activeId = try resolvedTranslationId(translationId, in: db)
        let sql = """
        SELECT translation_id, book_number, chapter_number, verse_number, verse_text
        FROM verses
        WHERE translation_id = ? AND book_number = ? AND chapter_number = ?
        ORDER BY verse_number ASC
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, activeId, -1, SQLITE_TRANSIENT_VALUE)
        sqlite3_bind_int(stmt, 2, Int32(bookNumber))
        sqlite3_bind_int(stmt, 3, Int32(chapterNumber))

        var items: [BibleVerseRecord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            items.append(
                BibleVerseRecord(
                    translationId: colString(stmt, 0),
                    bookNumber: Int(sqlite3_column_int(stmt, 1)),
                    chapterNumber: Int(sqlite3_column_int(stmt, 2)),
                    verseNumber: Int(sqlite3_column_int(stmt, 3)),
                    text: colString(stmt, 4)
                )
            )
        }
        return items
    }

    public func passageChapters(
        translationId: String,
        passage: PassageRange
    ) throws -> [BibleChapterSection] {
        let db = try connection(for: translationId)
        let activeId = try resolvedTranslationId(translationId, in: db)
        let startV = passage.startVerse ?? 1
        let endV = passage.endVerse ?? 9999
        let sql = """
        SELECT translation_id, book_number, chapter_number, verse_number, verse_text
        FROM verses
        WHERE translation_id = ?
          AND book_number = ?
          AND (chapter_number > ? OR (chapter_number = ? AND verse_number >= ?))
          AND (chapter_number < ? OR (chapter_number = ? AND verse_number <= ?))
        ORDER BY chapter_number ASC, verse_number ASC
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, activeId, -1, SQLITE_TRANSIENT_VALUE)
        sqlite3_bind_int(stmt, 2, Int32(passage.bookNumber))
        sqlite3_bind_int(stmt, 3, Int32(passage.startChapter))
        sqlite3_bind_int(stmt, 4, Int32(passage.startChapter))
        sqlite3_bind_int(stmt, 5, Int32(startV))
        sqlite3_bind_int(stmt, 6, Int32(passage.endChapter))
        sqlite3_bind_int(stmt, 7, Int32(passage.endChapter))
        sqlite3_bind_int(stmt, 8, Int32(endV))

        var grouped: [Int: [BibleVerseRecord]] = [:]
        var orderedChapters: [Int] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let record = BibleVerseRecord(
                translationId: colString(stmt, 0),
                bookNumber: Int(sqlite3_column_int(stmt, 1)),
                chapterNumber: Int(sqlite3_column_int(stmt, 2)),
                verseNumber: Int(sqlite3_column_int(stmt, 3)),
                text: colString(stmt, 4)
            )
            if grouped[record.chapterNumber] == nil {
                orderedChapters.append(record.chapterNumber)
                grouped[record.chapterNumber] = []
            }
            grouped[record.chapterNumber]?.append(record)
        }
        return orderedChapters.map { ch in
            BibleChapterSection(chapterNumber: ch, verses: grouped[ch] ?? [])
        }
    }

    public func searchVerses(
        translationId: String,
        query: String,
        limit: Int = 80
    ) throws -> [BibleSearchHit] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        if let parsed = BibleReferenceParser.parse(trimmed) {
            let chapter = parsed.chapterNumber ?? 1
            let verses = try chapterVerses(
                translationId: translationId,
                bookNumber: parsed.bookNumber,
                chapterNumber: chapter
            )
            let filtered = if let v = parsed.verseNumber {
                verses.filter { $0.verseNumber == v }
            } else {
                Array(verses.prefix(12))
            }
            return filtered.map {
                BibleSearchHit(
                    bookNumber: $0.bookNumber,
                    bookName: CanonicalBibleCatalog.bookName(number: $0.bookNumber),
                    chapterNumber: $0.chapterNumber,
                    verseNumber: $0.verseNumber,
                    text: $0.text
                )
            }
        }

        let db = try connection(for: translationId)
        let activeId = try resolvedTranslationId(translationId, in: db)

        // Use FTS5 on bundled translations, LIKE fallback on downloaded translations
        if try isBundledTranslation(activeId) {
            let ftsTokens = trimmed
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { !$0.isEmpty }
                .map { "\"\($0)\"*" }
            guard !ftsTokens.isEmpty else { return [] }
            let ftsQuery = ftsTokens.joined(separator: " ")
            let sql = """
            SELECT v.book_number, v.chapter_number, v.verse_number, v.verse_text
            FROM verses_fts
            JOIN verses v ON v.id = verses_fts.rowid
            WHERE verses_fts MATCH ? AND v.translation_id = ?
            ORDER BY v.book_number ASC, v.chapter_number ASC, v.verse_number ASC
            LIMIT ?
            """
            var stmt: OpaquePointer?
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_text(stmt, 1, ftsQuery, -1, SQLITE_TRANSIENT_VALUE)
                sqlite3_bind_text(stmt, 2, activeId, -1, SQLITE_TRANSIENT_VALUE)
                sqlite3_bind_int(stmt, 3, Int32(limit))
                var hits: [BibleSearchHit] = []
                while sqlite3_step(stmt) == SQLITE_ROW {
                    let bNum = Int(sqlite3_column_int(stmt, 0))
                    hits.append(
                        BibleSearchHit(
                            bookNumber: bNum,
                            bookName: CanonicalBibleCatalog.bookName(number: bNum),
                            chapterNumber: Int(sqlite3_column_int(stmt, 1)),
                            verseNumber: Int(sqlite3_column_int(stmt, 2)),
                            text: colString(stmt, 3)
                        )
                    )
                }
                return hits
            }
        }

        let sql = """
        SELECT book_number, chapter_number, verse_number, verse_text
        FROM verses
        WHERE translation_id = ? AND verse_text LIKE ?
        ORDER BY book_number ASC, chapter_number ASC, verse_number ASC
        LIMIT ?
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, activeId, -1, SQLITE_TRANSIENT_VALUE)
        sqlite3_bind_text(stmt, 2, "%\(trimmed)%", -1, SQLITE_TRANSIENT_VALUE)
        sqlite3_bind_int(stmt, 3, Int32(limit))
        var hits: [BibleSearchHit] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let bNum = Int(sqlite3_column_int(stmt, 0))
            hits.append(
                BibleSearchHit(
                    bookNumber: bNum,
                    bookName: CanonicalBibleCatalog.bookName(number: bNum),
                    chapterNumber: Int(sqlite3_column_int(stmt, 1)),
                    verseNumber: Int(sqlite3_column_int(stmt, 2)),
                    text: colString(stmt, 3)
                )
            )
        }
        return hits
    }

    public func chapterWordCounts(translationId: String) throws -> [String: Int] {
        let db = try connection(for: translationId)
        let activeId = try resolvedTranslationId(translationId, in: db)
        let sql = "SELECT book_number, chapter_number, word_count FROM chapters WHERE translation_id = ?"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, activeId, -1, SQLITE_TRANSIENT_VALUE)
        var counts: [String: Int] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let key = "\(sqlite3_column_int(stmt, 0)):\(sqlite3_column_int(stmt, 1))"
            counts[key] = Int(sqlite3_column_int(stmt, 2))
        }
        return counts
    }

    public func installDownloadedTranslation(
        meta: BibleTranslationInfo,
        books: [(bookNumber: Int, chapters: [(chapterNumber: Int, verses: [(verseNumber: Int, text: String)])])]
    ) throws {
        let totalChapters = books.reduce(0) { $0 + $1.chapters.count }
        let totalVerses = books.reduce(0) { sum, book in
            sum + book.chapters.reduce(0) { $0 + $1.verses.count }
        }
        guard books.count == CanonicalBibleCatalog.totalBooks,
              totalChapters == CanonicalBibleCatalog.totalChapters,
              totalVerses > 20_000
        else {
            throw BibleDatabaseError.invalidTranslationPayload(
                "Invalid translation package: \(books.count) books, \(totalChapters) chapters, \(totalVerses) verses."
            )
        }

        let extra = try openExtraIfNeeded()
        try exec(extra, sql: "BEGIN TRANSACTION;")
        do {
            try execDelete(extra, sql: "DELETE FROM verses WHERE translation_id = ?", arg: meta.id)
            try execDelete(extra, sql: "DELETE FROM chapters WHERE translation_id = ?", arg: meta.id)
            try execDelete(extra, sql: "DELETE FROM translations WHERE id = ?", arg: meta.id)

            var tStmt: OpaquePointer?
            let tSql = """
            INSERT INTO translations (id, code, name, language, license_name, license_details, source_url, verse_count)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """
            guard sqlite3_prepare_v2(extra, tSql, -1, &tStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
            }
            defer { sqlite3_finalize(tStmt) }
            sqlite3_bind_text(tStmt, 1, meta.id, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 2, meta.code, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 3, meta.name, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 4, meta.language, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 5, meta.licenseName, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 6, meta.licenseDetails, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_text(tStmt, 7, meta.sourceUrl, -1, SQLITE_TRANSIENT_VALUE)
            sqlite3_bind_int(tStmt, 8, Int32(totalVerses))
            guard sqlite3_step(tStmt) == SQLITE_DONE else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
            }

            var cStmt: OpaquePointer?
            let cSql = "INSERT INTO chapters (translation_id, book_number, chapter_number, verse_count, word_count) VALUES (?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(extra, cSql, -1, &cStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
            }
            defer { sqlite3_finalize(cStmt) }

            var vStmt: OpaquePointer?
            let vSql = "INSERT INTO verses (translation_id, book_number, chapter_number, verse_number, verse_text) VALUES (?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(extra, vSql, -1, &vStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
            }
            defer { sqlite3_finalize(vStmt) }

            for book in books {
                for ch in book.chapters {
                    let wordCount = ch.verses.reduce(0) { $0 + $1.text.split(whereSeparator: \.isWhitespace).count }
                    sqlite3_reset(cStmt)
                    sqlite3_bind_text(cStmt, 1, meta.id, -1, SQLITE_TRANSIENT_VALUE)
                    sqlite3_bind_int(cStmt, 2, Int32(book.bookNumber))
                    sqlite3_bind_int(cStmt, 3, Int32(ch.chapterNumber))
                    sqlite3_bind_int(cStmt, 4, Int32(ch.verses.count))
                    sqlite3_bind_int(cStmt, 5, Int32(wordCount))
                    guard sqlite3_step(cStmt) == SQLITE_DONE else {
                        throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
                    }

                    for verse in ch.verses {
                        sqlite3_reset(vStmt)
                        sqlite3_bind_text(vStmt, 1, meta.id, -1, SQLITE_TRANSIENT_VALUE)
                        sqlite3_bind_int(vStmt, 2, Int32(book.bookNumber))
                        sqlite3_bind_int(vStmt, 3, Int32(ch.chapterNumber))
                        sqlite3_bind_int(vStmt, 4, Int32(verse.verseNumber))
                        sqlite3_bind_text(vStmt, 5, verse.text, -1, SQLITE_TRANSIENT_VALUE)
                        guard sqlite3_step(vStmt) == SQLITE_DONE else {
                            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(extra)))
                        }
                    }
                }
            }
            try exec(extra, sql: "COMMIT;")
        } catch {
            try? exec(extra, sql: "ROLLBACK;")
            throw error
        }
    }

    private func resolvedTranslationId(_ requested: String, in db: OpaquePointer) throws -> String {
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT id FROM translations WHERE id = ? LIMIT 1", -1, &stmt, nil) == SQLITE_OK {
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, requested, -1, SQLITE_TRANSIENT_VALUE)
            if sqlite3_step(stmt) == SQLITE_ROW {
                return colString(stmt, 0)
            }
        }
        return "BSB"
    }

    private func execDelete(_ db: OpaquePointer, sql: String, arg: String) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, arg, -1, SQLITE_TRANSIENT_VALUE)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
    }

    private func exec(_ db: OpaquePointer, sql: String) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errMsg) != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? "SQLite exec failure"
            if let errMsg { sqlite3_free(errMsg) }
            throw BibleDatabaseError.sqliteFailure(msg)
        }
    }

    private func colString(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let ptr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: ptr)
    }

    private final class BundleFinder {}
}
