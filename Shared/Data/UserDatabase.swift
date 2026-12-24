import Foundation
import SQLite3

private let SQLITE_TRANSIENT_USER = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

public struct UserPreferencesState: Codable, Sendable, Equatable {
    public var onboardingCompleted: Bool = false
    public var preferredTranslationId: String = "BSB"
    public var themeMode: AppThemeMode = .system
    public var readerFontSizePt: Double = 20.0
    public var readerLineSpacing: Double = 1.48
    public var readerUseSerif: Bool = true
    public var audioSpeechRate: Float = 0.50
    public var audioPitch: Float = 1.0
    public var selectedTimeZoneId: String = TimeZone.current.identifier
}

public struct ReminderPreferencesState: Codable, Sendable, Equatable {
    public var isEnabled: Bool = true
    public var hour: Int = 6
    public var minute: Int = 30
    public var timeZoneId: String = TimeZone.current.identifier
    public var showVersePreview: Bool = true
}

public struct WallpaperPreferencesState: Codable, Sendable, Equatable {
    public var isEnabled: Bool = false
    public var hasUserConsent: Bool = false
    public var template: WallpaperTemplate = .classicBible
    public var fontStyle: WallpaperFontStyle = .serif
    public var fontSizeScale: Double = 1.0
    public var textAlignment: WallpaperTextAlign = .center
    public var excerptLength: WallpaperExcerptLength = .medium
    public var backgroundOpacity: Double = 0.92
    public var showBranding: Bool = true
    public var showDate: Bool = true
}

public struct PassageAssignmentState: Sendable, Hashable, Identifiable {
    public let dayNumber: Int
    public let sectionIndex: Int
    public let section: ReadingSection
    public let bookNumber: Int
    public let bookName: String
    public let startChapter: Int
    public let startVerse: Int?
    public let endChapter: Int
    public let endVerse: Int?
    public let displayTitle: String
    public let estimatedMinutes: Int
    public let status: ReadingStatus

    public var id: String { "\(dayNumber):\(sectionIndex)" }

    public var asPassageRange: PassageRange {
        PassageRange(
            section: section,
            bookNumber: bookNumber,
            bookName: bookName,
            startChapter: startChapter,
            startVerse: startVerse,
            endChapter: endChapter,
            endVerse: endVerse,
            displayTitle: displayTitle
        )
    }
}

public struct DailyAssignmentState: Sendable, Hashable, Identifiable {
    public let planId: Int64
    public let dayNumber: Int
    public let monthNumber: Int
    public let dayOfMonth: Int
    public let scheduledDate: SimpleCalendarDate
    public let chapters: [ChapterRef]
    public let passages: [PassageAssignmentState]
    public let dayStatus: ReadingStatus
    public let summaryTitle: String
    public let estimatedMinutes: Int
    public let encouragementNote: String

    public var id: Int { dayNumber }
}

public struct StudyMonthSummary: Sendable, Hashable, Identifiable {
    public let monthNumber: Int
    public let monthName: String
    public let shortName: String
    public let days: [DailyAssignmentState]
    public let completedPortions: Int
    public let totalPortions: Int
    public let completedDays: Int

    public var id: Int { monthNumber }
    public var fraction: Double {
        totalPortions == 0 ? 0 : Double(completedPortions) / Double(totalPortions)
    }
}

public struct MonthlyProgressItem: Sendable, Hashable, Identifiable {
    public let year: Int
    public let month: Int
    public let label: String
    public let completedDays: Int
    public let totalDays: Int

    public var id: String { "\(year)-\(month)" }
}

public struct MilestoneItem: Sendable, Hashable, Identifiable {
    public let title: String
    public let subtitle: String
    public let completedChapters: Int
    public let totalChapters: Int

    public var id: String { title }
    public var isCompleted: Bool { totalChapters > 0 && completedChapters >= totalChapters }
    public var fraction: Double {
        totalChapters == 0 ? 0 : Double(completedChapters) / Double(totalChapters)
    }
}

public struct ActivePlanMeta: Sendable, Equatable {
    public let id: Int64
    public let name: String
    public let planType: ReadingPlanType
    public let startDate: SimpleCalendarDate
    public let catchUpMode: CatchUpMode
    public let timeZoneId: String
}

public struct JourneyDashboardState: Sendable {
    public let plan: ActivePlanMeta?
    public let assignments: [DailyAssignmentState]
    public let studyMonths: [StudyMonthSummary]
    public let currentCalendarDay: Int
    public let activeReadingDay: DailyAssignmentState?
    public let missedDays: [DailyAssignmentState]
    public let outstandingMissedChaptersCount: Int
    public let completedPassagesCount: Int
    public let totalPassagesCount: Int
    public let ntCompletedCount: Int
    public let ntTotalCount: Int
    public let otCompletedCount: Int
    public let otTotalCount: Int
    public let completedChaptersCount: Int
    public let remainingChaptersCount: Int
    public let annualCompletionPercent: Double
    public let completedBooksCount: Int
    public let currentStreakDays: Int
    public let monthlyProgress: [MonthlyProgressItem]
    public let milestones: [MilestoneItem]
    public let isBibleCompleted: Bool
}

public struct BookmarkRecord: Sendable, Hashable, Identifiable {
    public let id: Int64
    public let bookNumber: Int
    public let chapterNumber: Int
    public let verseNumber: Int
    public let label: String
    public let note: String
    public let createdAtEpochMs: Int64

    public var referenceLabel: String {
        "\(CanonicalBibleCatalog.bookName(number: bookNumber)) \(chapterNumber):\(verseNumber)"
    }
}

public struct HighlightRecord: Sendable, Hashable, Identifiable {
    public let id: Int64
    public let bookNumber: Int
    public let chapterNumber: Int
    public let verseNumber: Int
    public let colorHex: Int64
    public let colorName: String
    public let createdAtEpochMs: Int64

    public var key: String { "\(bookNumber):\(chapterNumber):\(verseNumber)" }
}

public struct JournalEntryRecord: Sendable, Hashable, Identifiable {
    public let id: Int64
    public let title: String
    public let promptUsed: String
    public let content: String
    public let bookNumber: Int?
    public let chapterNumber: Int?
    public let verseNumber: Int?
    public let readingDayNumber: Int?
    public let referenceLabel: String
    public let createdAtEpochMs: Int64
    public let updatedAtEpochMs: Int64
}

public struct ChapterReadingProgressRecord: Sendable, Hashable {
    public let bookNumber: Int
    public let chapterNumber: Int
    public let status: ReadingStatus
    public let lastReadVerse: Int
    public let scrollOffset: Int
    public let completedAtEpochMs: Int64?
}

public struct PassageReadingProgressRecord: Sendable, Hashable {
    public let dayNumber: Int
    public let sectionIndex: Int
    public let status: ReadingStatus
    public let lastReadChapter: Int
    public let lastReadVerse: Int
    public let scrollOffset: Int
    public let completedAtEpochMs: Int64?
}

public actor UserDatabase {
    public static let shared = UserDatabase()

    private var dbHandle: OpaquePointer?

    private init() {}

    private func openIfNeeded() throws -> OpaquePointer {
        if let dbHandle { return dbHandle }
        let url = AppGroupPaths.userDatabaseURL()
        var db: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &db, flags, nil) == SQLITE_OK, let opened = db else {
            let msg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unable to open UserDatabase"
            if let db { sqlite3_close(db) }
            throw BibleDatabaseError.sqliteFailure(msg)
        }
        try exec(opened, sql: """
        PRAGMA journal_mode = WAL;
        PRAGMA foreign_keys = ON;
        CREATE TABLE IF NOT EXISTS kv_settings (
            key TEXT PRIMARY KEY NOT NULL,
            value TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS reading_plans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            plan_type TEXT NOT NULL,
            start_date_epoch_day INTEGER NOT NULL,
            time_zone_id TEXT NOT NULL,
            catch_up_mode TEXT NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at_ms INTEGER NOT NULL
        );
        CREATE TABLE IF NOT EXISTS reading_assignments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            plan_id INTEGER NOT NULL REFERENCES reading_plans(id) ON DELETE CASCADE,
            day_number INTEGER NOT NULL,
            month_number INTEGER NOT NULL,
            day_of_month INTEGER NOT NULL,
            scheduled_epoch_day INTEGER NOT NULL,
            summary_title TEXT NOT NULL,
            estimated_minutes INTEGER NOT NULL,
            encouragement_note TEXT NOT NULL,
            UNIQUE(plan_id, day_number)
        );
        CREATE TABLE IF NOT EXISTS reading_assignment_chapters (
            plan_id INTEGER NOT NULL,
            day_number INTEGER NOT NULL,
            order_index INTEGER NOT NULL,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            PRIMARY KEY (plan_id, day_number, order_index)
        );
        CREATE TABLE IF NOT EXISTS reading_passages (
            plan_id INTEGER NOT NULL,
            day_number INTEGER NOT NULL,
            section_index INTEGER NOT NULL,
            section_label TEXT NOT NULL,
            book_number INTEGER NOT NULL,
            start_chapter INTEGER NOT NULL,
            start_verse INTEGER,
            end_chapter INTEGER NOT NULL,
            end_verse INTEGER,
            display_title TEXT NOT NULL,
            estimated_minutes INTEGER NOT NULL,
            PRIMARY KEY (plan_id, day_number, section_index)
        );
        CREATE TABLE IF NOT EXISTS reading_progress (
            plan_id INTEGER NOT NULL,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            status TEXT NOT NULL,
            last_read_verse INTEGER NOT NULL DEFAULT 1,
            scroll_offset INTEGER NOT NULL DEFAULT 0,
            completed_at_ms INTEGER,
            PRIMARY KEY (plan_id, book_number, chapter_number)
        );
        CREATE TABLE IF NOT EXISTS passage_progress (
            plan_id INTEGER NOT NULL,
            day_number INTEGER NOT NULL,
            section_index INTEGER NOT NULL,
            status TEXT NOT NULL,
            last_read_chapter INTEGER NOT NULL DEFAULT 1,
            last_read_verse INTEGER NOT NULL DEFAULT 1,
            scroll_offset INTEGER NOT NULL DEFAULT 0,
            completed_at_ms INTEGER,
            PRIMARY KEY (plan_id, day_number, section_index)
        );
        CREATE TABLE IF NOT EXISTS bookmarks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            verse_number INTEGER NOT NULL,
            label TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL,
            UNIQUE(book_number, chapter_number, verse_number)
        );
        CREATE TABLE IF NOT EXISTS highlights (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_number INTEGER NOT NULL,
            chapter_number INTEGER NOT NULL,
            verse_number INTEGER NOT NULL,
            color_hex INTEGER NOT NULL,
            color_name TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL,
            UNIQUE(book_number, chapter_number, verse_number)
        );
        CREATE TABLE IF NOT EXISTS journal_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            prompt_used TEXT NOT NULL,
            content TEXT NOT NULL,
            book_number INTEGER,
            chapter_number INTEGER,
            verse_number INTEGER,
            reading_day_number INTEGER,
            reference_label TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL,
            updated_at_ms INTEGER NOT NULL
        );
        """)
        dbHandle = opened
        return opened
    }

    // MARK: - Preferences

    public func loadUserPreferences() throws -> UserPreferencesState {
        try loadJSONSetting(key: "user_preferences", defaultValue: UserPreferencesState())
    }

    public func saveUserPreferences(_ prefs: UserPreferencesState) throws {
        try saveJSONSetting(key: "user_preferences", value: prefs)
    }

    public func loadReminderPreferences() throws -> ReminderPreferencesState {
        try loadJSONSetting(key: "reminder_preferences", defaultValue: ReminderPreferencesState())
    }

    public func saveReminderPreferences(_ prefs: ReminderPreferencesState) throws {
        try saveJSONSetting(key: "reminder_preferences", value: prefs)
    }

    public func loadWallpaperPreferences() throws -> WallpaperPreferencesState {
        try loadJSONSetting(key: "wallpaper_preferences", defaultValue: WallpaperPreferencesState())
    }

    public func saveWallpaperPreferences(_ prefs: WallpaperPreferencesState) throws {
        try saveJSONSetting(key: "wallpaper_preferences", value: prefs)
    }

    private func loadJSONSetting<T: Decodable>(key: String, defaultValue: T) throws -> T {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT value FROM kv_settings WHERE key = ?", -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, key, -1, SQLITE_TRANSIENT_USER)
        guard sqlite3_step(stmt) == SQLITE_ROW,
              let raw = sqlite3_column_text(stmt, 0),
              let data = String(cString: raw).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(T.self, from: data)
        else {
            return defaultValue
        }
        return decoded
    }

    private func saveJSONSetting<T: Encodable>(key: String, value: T) throws {
        let db = try openIfNeeded()
        let encoded = try JSONEncoder().encode(value)
        let str = String(data: encoded, encoding: .utf8) ?? "{}"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "INSERT OR REPLACE INTO kv_settings (key, value) VALUES (?, ?)", -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, key, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_text(stmt, 2, str, -1, SQLITE_TRANSIENT_USER)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
    }

    // MARK: - Reading Plan Creation & Queries

    public func ensureDefaultPlanExists(
        preferredStartDate: SimpleCalendarDate? = nil,
        planType: ReadingPlanType = .oneYearStudyGuide,
        alignDec31OnLeapYear: Bool = false
    ) async throws {
        if try fetchActivePlanMeta() != nil { return }
        let prefs = try loadUserPreferences()
        let zone = prefs.selectedTimeZoneId.isEmpty ? TimeZone.current.identifier : prefs.selectedTimeZoneId
        let start = preferredStartDate ?? SimpleCalendarDate.today(timeZoneIdentifier: zone)
        try await createNewPlan(
            planType: planType,
            startDate: start,
            catchUpMode: .standard,
            alignDec31OnLeapYear: alignDec31OnLeapYear,
            preserveExistingProgress: false
        )
    }

    public func createNewPlan(
        planType: ReadingPlanType,
        startDate: SimpleCalendarDate,
        catchUpMode: CatchUpMode = .standard,
        alignDec31OnLeapYear: Bool = false,
        preserveExistingProgress: Bool = false
    ) async throws {
        let prefs = try loadUserPreferences()
        let zone = prefs.selectedTimeZoneId.isEmpty ? TimeZone.current.identifier : prefs.selectedTimeZoneId
        let counts = (try? await BibleDatabase.shared.chapterWordCounts(translationId: prefs.preferredTranslationId)) ?? [:]
        let schedule = ReadingPlanEngine.generatePlan(
            planType: planType,
            startDate: startDate,
            alignDec31OnLeapYear: alignDec31OnLeapYear,
            chapterWordCounts: counts
        )
        let validation = ReadingPlanEngine.validateSchedule(planType: planType, schedule: schedule)
        if !validation.isValid {
            throw BibleDatabaseError.invalidTranslationPayload(validation.errors.joined(separator: "; "))
        }

        let db = try openIfNeeded()
        var preservedChapters: [ChapterReadingProgressRecord] = []
        if preserveExistingProgress, let existing = try fetchActivePlanMeta() {
            preservedChapters = try fetchChapterProgress(planId: existing.id).values.filter { $0.status == .completed }
        }

        try exec(db, sql: "BEGIN TRANSACTION;")
        do {
            try exec(db, sql: "UPDATE reading_plans SET is_active = 0;")

            var pStmt: OpaquePointer?
            let pSql = """
            INSERT INTO reading_plans (name, plan_type, start_date_epoch_day, time_zone_id, catch_up_mode, is_active, created_at_ms)
            VALUES (?, ?, ?, ?, ?, 1, ?)
            """
            guard sqlite3_prepare_v2(db, pSql, -1, &pStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(pStmt) }
            sqlite3_bind_text(pStmt, 1, planType.displayName, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(pStmt, 2, planType.rawValue, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_int64(pStmt, 3, startDate.epochDay)
            sqlite3_bind_text(pStmt, 4, zone, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(pStmt, 5, catchUpMode.rawValue, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_int64(pStmt, 6, Int64(Date().timeIntervalSince1970 * 1000))
            guard sqlite3_step(pStmt) == SQLITE_DONE else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            let newPlanId = sqlite3_last_insert_rowid(db)

            var aStmt: OpaquePointer?
            let aSql = """
            INSERT INTO reading_assignments
            (plan_id, day_number, month_number, day_of_month, scheduled_epoch_day, summary_title, estimated_minutes, encouragement_note)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """
            guard sqlite3_prepare_v2(db, aSql, -1, &aStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(aStmt) }

            var cStmt: OpaquePointer?
            let cSql = """
            INSERT INTO reading_assignment_chapters (plan_id, day_number, order_index, book_number, chapter_number)
            VALUES (?, ?, ?, ?, ?)
            """
            guard sqlite3_prepare_v2(db, cSql, -1, &cStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(cStmt) }

            var passStmt: OpaquePointer?
            let passSql = """
            INSERT INTO reading_passages
            (plan_id, day_number, section_index, section_label, book_number, start_chapter, start_verse, end_chapter, end_verse, display_title, estimated_minutes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
            guard sqlite3_prepare_v2(db, passSql, -1, &passStmt, nil) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(passStmt) }

            for day in schedule {
                sqlite3_reset(aStmt)
                sqlite3_bind_int64(aStmt, 1, newPlanId)
                sqlite3_bind_int(aStmt, 2, Int32(day.dayNumber))
                sqlite3_bind_int(aStmt, 3, Int32(day.monthNumber))
                sqlite3_bind_int(aStmt, 4, Int32(day.dayOfMonth))
                sqlite3_bind_int64(aStmt, 5, day.scheduledDate.epochDay)
                sqlite3_bind_text(aStmt, 6, day.summaryTitle, -1, SQLITE_TRANSIENT_USER)
                sqlite3_bind_int(aStmt, 7, Int32(day.estimatedMinutes))
                sqlite3_bind_text(aStmt, 8, day.encouragementNote, -1, SQLITE_TRANSIENT_USER)
                guard sqlite3_step(aStmt) == SQLITE_DONE else {
                    throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
                }

                for (idx, ch) in day.chapters.enumerated() {
                    sqlite3_reset(cStmt)
                    sqlite3_bind_int64(cStmt, 1, newPlanId)
                    sqlite3_bind_int(cStmt, 2, Int32(day.dayNumber))
                    sqlite3_bind_int(cStmt, 3, Int32(idx))
                    sqlite3_bind_int(cStmt, 4, Int32(ch.bookNumber))
                    sqlite3_bind_int(cStmt, 5, Int32(ch.chapterNumber))
                    guard sqlite3_step(cStmt) == SQLITE_DONE else {
                        throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
                    }
                }

                for (idx, p) in day.passages.enumerated() {
                    sqlite3_reset(passStmt)
                    sqlite3_bind_int64(passStmt, 1, newPlanId)
                    sqlite3_bind_int(passStmt, 2, Int32(day.dayNumber))
                    sqlite3_bind_int(passStmt, 3, Int32(idx))
                    sqlite3_bind_text(passStmt, 4, p.section.rawValue, -1, SQLITE_TRANSIENT_USER)
                    sqlite3_bind_int(passStmt, 5, Int32(p.bookNumber))
                    sqlite3_bind_int(passStmt, 6, Int32(p.startChapter))
                    if let sv = p.startVerse { sqlite3_bind_int(passStmt, 7, Int32(sv)) } else { sqlite3_bind_null(passStmt, 7) }
                    sqlite3_bind_int(passStmt, 8, Int32(p.endChapter))
                    if let ev = p.endVerse { sqlite3_bind_int(passStmt, 9, Int32(ev)) } else { sqlite3_bind_null(passStmt, 9) }
                    sqlite3_bind_text(passStmt, 10, p.displayTitle, -1, SQLITE_TRANSIENT_USER)
                    sqlite3_bind_int(
                        passStmt,
                        11,
                        Int32(ReadingPlanEngine.estimateSinglePassageMinutes(p, chapterWordCounts: counts))
                    )
                    guard sqlite3_step(passStmt) == SQLITE_DONE else {
                        throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
                    }
                }
            }

            if !preservedChapters.isEmpty {
                for ch in preservedChapters {
                    try upsertChapterProgressRow(db: db, planId: newPlanId, record: ch)
                }
            }
            try exec(db, sql: "COMMIT;")
        } catch {
            try? exec(db, sql: "ROLLBACK;")
            throw error
        }
    }

    public func updateCatchUpMode(_ mode: CatchUpMode) throws {
        guard let plan = try fetchActivePlanMeta() else { return }
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "UPDATE reading_plans SET catch_up_mode = ? WHERE id = ?", -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, mode.rawValue, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_int64(stmt, 2, plan.id)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
    }

    public func redistributeMissedDays() async throws -> String? {
        guard let plan = try fetchActivePlanMeta() else { return nil }
        let prefs = try loadUserPreferences()
        let zone = prefs.selectedTimeZoneId.isEmpty ? plan.timeZoneId : prefs.selectedTimeZoneId
        let today = SimpleCalendarDate.today(timeZoneIdentifier: zone)
        let dashboard = try loadJourneyDashboard()
        let currentDay = dashboard.currentCalendarDay
        let schedule = dashboard.assignments.map { day in
            ScheduledDayPlan(
                dayNumber: day.dayNumber,
                monthNumber: day.monthNumber,
                dayOfMonth: day.dayOfMonth,
                scheduledDate: day.scheduledDate,
                chapters: day.chapters,
                passages: day.passages.map(\.asPassageRange),
                summaryTitle: day.summaryTitle,
                estimatedMinutes: day.estimatedMinutes,
                encouragementNote: day.encouragementNote
            )
        }
        let chProgress = try fetchChapterProgress(planId: plan.id)
        let completedKeys = Set(chProgress.values.filter { $0.status == .completed }.map { "\($0.bookNumber):\($0.chapterNumber)" })
        let counts = (try? await BibleDatabase.shared.chapterWordCounts(translationId: prefs.preferredTranslationId)) ?? [:]

        let result = ReadingPlanEngine.computeCatchUpRedistribution(
            currentSchedule: schedule,
            completedChapterKeys: completedKeys,
            fromDay: currentDay,
            chapterWordCounts: counts
        )

        let db = try openIfNeeded()
        try exec(db, sql: "BEGIN TRANSACTION;")
        do {
            for updated in result.updatedDays {
                try execDeleteInt64Int(
                    db: db,
                    sql: "DELETE FROM reading_assignment_chapters WHERE plan_id = ? AND day_number = ?",
                    arg1: plan.id,
                    arg2: updated.dayNumber
                )
                try execDeleteInt64Int(
                    db: db,
                    sql: "DELETE FROM reading_passages WHERE plan_id = ? AND day_number = ?",
                    arg1: plan.id,
                    arg2: updated.dayNumber
                )

                var uStmt: OpaquePointer?
                guard sqlite3_prepare_v2(
                    db,
                    "UPDATE reading_assignments SET summary_title = ?, estimated_minutes = ?, encouragement_note = ? WHERE plan_id = ? AND day_number = ?",
                    -1,
                    &uStmt,
                    nil
                ) == SQLITE_OK else {
                    throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
                }
                sqlite3_bind_text(uStmt, 1, updated.summaryTitle, -1, SQLITE_TRANSIENT_USER)
                sqlite3_bind_int(uStmt, 2, Int32(updated.estimatedMinutes))
                sqlite3_bind_text(uStmt, 3, updated.encouragementNote, -1, SQLITE_TRANSIENT_USER)
                sqlite3_bind_int64(uStmt, 4, plan.id)
                sqlite3_bind_int(uStmt, 5, Int32(updated.dayNumber))
                sqlite3_step(uStmt)
                sqlite3_finalize(uStmt)

                for (idx, ch) in updated.chapters.enumerated() {
                    var cs: OpaquePointer?
                    sqlite3_prepare_v2(db, "INSERT INTO reading_assignment_chapters (plan_id, day_number, order_index, book_number, chapter_number) VALUES (?, ?, ?, ?, ?)", -1, &cs, nil)
                    sqlite3_bind_int64(cs, 1, plan.id)
                    sqlite3_bind_int(cs, 2, Int32(updated.dayNumber))
                    sqlite3_bind_int(cs, 3, Int32(idx))
                    sqlite3_bind_int(cs, 4, Int32(ch.bookNumber))
                    sqlite3_bind_int(cs, 5, Int32(ch.chapterNumber))
                    sqlite3_step(cs)
                    sqlite3_finalize(cs)
                }

                for (idx, p) in updated.passages.enumerated() {
                    var ps: OpaquePointer?
                    sqlite3_prepare_v2(
                        db,
                        "INSERT INTO reading_passages (plan_id, day_number, section_index, section_label, book_number, start_chapter, start_verse, end_chapter, end_verse, display_title, estimated_minutes) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        -1,
                        &ps,
                        nil
                    )
                    sqlite3_bind_int64(ps, 1, plan.id)
                    sqlite3_bind_int(ps, 2, Int32(updated.dayNumber))
                    sqlite3_bind_int(ps, 3, Int32(idx))
                    sqlite3_bind_text(ps, 4, p.section.rawValue, -1, SQLITE_TRANSIENT_USER)
                    sqlite3_bind_int(ps, 5, Int32(p.bookNumber))
                    sqlite3_bind_int(ps, 6, Int32(p.startChapter))
                    if let sv = p.startVerse { sqlite3_bind_int(ps, 7, Int32(sv)) } else { sqlite3_bind_null(ps, 7) }
                    sqlite3_bind_int(ps, 8, Int32(p.endChapter))
                    if let ev = p.endVerse { sqlite3_bind_int(ps, 9, Int32(ev)) } else { sqlite3_bind_null(ps, 9) }
                    sqlite3_bind_text(ps, 10, p.displayTitle, -1, SQLITE_TRANSIENT_USER)
                    sqlite3_bind_int(ps, 11, Int32(ReadingPlanEngine.estimateSinglePassageMinutes(p, chapterWordCounts: counts)))
                    sqlite3_step(ps)
                    sqlite3_finalize(ps)
                }
            }
            try exec(db, sql: "COMMIT;")
        } catch {
            try? exec(db, sql: "ROLLBACK;")
            throw error
        }
        try updateCatchUpMode(.catchUp)
        _ = today
        return String(
            format: "Redistributed %d unfinished chapters cleanly (~%.1f chapters/day).",
            result.remainingChaptersCount,
            result.averageChaptersPerRemainingDay
        )
    }

    // MARK: - Passage & Chapter Progress

    public func markPassageOpened(
        dayNumber: Int,
        sectionIndex: Int,
        bookNumber: Int,
        chapterNumber: Int
    ) throws {
        guard let plan = try fetchActivePlanMeta() else { return }
        let db = try openIfNeeded()
        let pProgress = try fetchPassageProgress(planId: plan.id)
        let key = "\(dayNumber):\(sectionIndex)"
        if pProgress[key]?.status != .completed {
            try upsertPassageProgressRow(
                db: db,
                planId: plan.id,
                record: PassageReadingProgressRecord(
                    dayNumber: dayNumber,
                    sectionIndex: sectionIndex,
                    status: .inProgress,
                    lastReadChapter: pProgress[key]?.lastReadChapter ?? chapterNumber,
                    lastReadVerse: pProgress[key]?.lastReadVerse ?? 1,
                    scrollOffset: pProgress[key]?.scrollOffset ?? 0,
                    completedAtEpochMs: nil
                )
            )
        }

        let cProgress = try fetchChapterProgress(planId: plan.id)
        let chKey = "\(bookNumber):\(chapterNumber)"
        if cProgress[chKey]?.status != .completed {
            try upsertChapterProgressRow(
                db: db,
                planId: plan.id,
                record: ChapterReadingProgressRecord(
                    bookNumber: bookNumber,
                    chapterNumber: chapterNumber,
                    status: .inProgress,
                    lastReadVerse: cProgress[chKey]?.lastReadVerse ?? 1,
                    scrollOffset: cProgress[chKey]?.scrollOffset ?? 0,
                    completedAtEpochMs: nil
                )
            )
        }
    }

    public func setPassageCompleted(
        dayNumber: Int,
        sectionIndex: Int,
        completed: Bool
    ) throws {
        guard let plan = try fetchActivePlanMeta() else { return }
        let db = try openIfNeeded()
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let existing = try fetchPassageProgress(planId: plan.id)["\(dayNumber):\(sectionIndex)"]
        let record = PassageReadingProgressRecord(
            dayNumber: dayNumber,
            sectionIndex: sectionIndex,
            status: completed ? .completed : .notStarted,
            lastReadChapter: existing?.lastReadChapter ?? 1,
            lastReadVerse: existing?.lastReadVerse ?? 1,
            scrollOffset: existing?.scrollOffset ?? 0,
            completedAtEpochMs: completed ? nowMs : nil
        )
        try upsertPassageProgressRow(db: db, planId: plan.id, record: record)

        // Sync chapter completion when full-chapter ranges are completed
        let dayPassages = try fetchPassages(planId: plan.id).filter { $0.dayNumber == dayNumber }
        if let target = dayPassages.first(where: { $0.sectionIndex == sectionIndex }) {
            let isSubChapter = (target.startVerse != nil || target.endVerse != nil)
            if completed && !isSubChapter {
                for ch in target.startChapter...target.endChapter {
                    try upsertChapterProgressRow(
                        db: db,
                        planId: plan.id,
                        record: ChapterReadingProgressRecord(
                            bookNumber: target.bookNumber,
                            chapterNumber: ch,
                            status: .completed,
                            lastReadVerse: 1,
                            scrollOffset: 0,
                            completedAtEpochMs: nowMs
                        )
                    )
                }
            } else if completed {
                let firstFullCh = target.startChapter
                let lastFullCh = target.endChapter
                if lastFullCh > firstFullCh + 1 {
                    for ch in (firstFullCh + 1)..<lastFullCh {
                        try upsertChapterProgressRow(
                            db: db,
                            planId: plan.id,
                            record: ChapterReadingProgressRecord(
                                bookNumber: target.bookNumber,
                                chapterNumber: ch,
                                status: .completed,
                                lastReadVerse: 1,
                                scrollOffset: 0,
                                completedAtEpochMs: nowMs
                            )
                        )
                    }
                }
                // Also mark boundary chapters completed when all passages touching that chapter are done
                let allPassages = try fetchPassages(planId: plan.id)
                let pMap = try fetchPassageProgress(planId: plan.id)
                for ch in firstFullCh...lastFullCh {
                    let touching = allPassages.filter {
                        $0.bookNumber == target.bookNumber && ($0.startChapter...$0.endChapter).contains(ch)
                    }
                    if touching.allSatisfy({ pMap["\($0.dayNumber):\($0.sectionIndex)"]?.status == .completed }) {
                        try upsertChapterProgressRow(
                            db: db,
                            planId: plan.id,
                            record: ChapterReadingProgressRecord(
                                bookNumber: target.bookNumber,
                                chapterNumber: ch,
                                status: .completed,
                                lastReadVerse: 1,
                                scrollOffset: 0,
                                completedAtEpochMs: nowMs
                            )
                        )
                    }
                }
            }
        }
    }

    public func togglePassageCompleted(dayNumber: Int, sectionIndex: Int) throws -> Bool {
        guard let plan = try fetchActivePlanMeta() else { return false }
        let pMap = try fetchPassageProgress(planId: plan.id)
        let currentlyDone = pMap["\(dayNumber):\(sectionIndex)"]?.status == .completed
        let next = !currentlyDone
        try setPassageCompleted(dayNumber: dayNumber, sectionIndex: sectionIndex, completed: next)
        return next
    }

    public func setChapterCompleted(bookNumber: Int, chapterNumber: Int, completed: Bool) throws {
        guard let plan = try fetchActivePlanMeta() else { return }
        let db = try openIfNeeded()
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        try upsertChapterProgressRow(
            db: db,
            planId: plan.id,
            record: ChapterReadingProgressRecord(
                bookNumber: bookNumber,
                chapterNumber: chapterNumber,
                status: completed ? .completed : .notStarted,
                lastReadVerse: 1,
                scrollOffset: 0,
                completedAtEpochMs: completed ? nowMs : nil
            )
        )
    }

    public func fetchChapterProgressMap() throws -> [String: ChapterReadingProgressRecord] {
        guard let plan = try fetchActivePlanMeta() else { return [:] }
        return try fetchChapterProgress(planId: plan.id)
    }

    public func fetchPassageProgressMap() throws -> [String: PassageReadingProgressRecord] {
        guard let plan = try fetchActivePlanMeta() else { return [:] }
        return try fetchPassageProgress(planId: plan.id)
    }

    // MARK: - Dashboard Assembly

    public func loadJourneyDashboard() throws -> JourneyDashboardState {
        let plan = try fetchActivePlanMeta()
        let prefs = try loadUserPreferences()
        guard let plan else {
            return JourneyDashboardState(
                plan: nil,
                assignments: [],
                studyMonths: [],
                currentCalendarDay: 1,
                activeReadingDay: nil,
                missedDays: [],
                outstandingMissedChaptersCount: 0,
                completedPassagesCount: 0,
                totalPassagesCount: 0,
                ntCompletedCount: 0,
                ntTotalCount: 0,
                otCompletedCount: 0,
                otTotalCount: 0,
                completedChaptersCount: 0,
                remainingChaptersCount: CanonicalBibleCatalog.totalChapters,
                annualCompletionPercent: 0,
                completedBooksCount: 0,
                currentStreakDays: 0,
                monthlyProgress: [],
                milestones: [],
                isBibleCompleted: false
            )
        }

        let db = try openIfNeeded()
        let chapterProgress = try fetchChapterProgress(planId: plan.id)
        let passageProgress = try fetchPassageProgress(planId: plan.id)
        let rawAssignments = try fetchAssignments(planId: plan.id)
        let chaptersByDay = try fetchAssignmentChapters(planId: plan.id)
        let passagesByDay = try fetchPassagesGrouped(planId: plan.id)

        let assignments: [DailyAssignmentState] = rawAssignments.map { row in
            let chs = chaptersByDay[row.dayNumber] ?? []
            let rawPassages = passagesByDay[row.dayNumber] ?? []
            let pStates: [PassageAssignmentState] = rawPassages.map { p in
                let pRec = passageProgress["\(row.dayNumber):\(p.sectionIndex)"]
                let status: ReadingStatus
                if let pRec {
                    status = pRec.status
                } else if p.startVerse == nil && p.endVerse == nil {
                    let chStatuses = (p.startChapter...p.endChapter).map {
                        chapterProgress["\(p.bookNumber):\($0)"]?.status ?? .notStarted
                    }
                    status = ReadingPlanEngine.computeDayStatus(fromPassageStatuses: chStatuses)
                } else {
                    status = .notStarted
                }
                return PassageAssignmentState(
                    dayNumber: row.dayNumber,
                    sectionIndex: p.sectionIndex,
                    section: ReadingSection(rawValue: p.sectionLabel) ?? .read,
                    bookNumber: p.bookNumber,
                    bookName: CanonicalBibleCatalog.bookName(number: p.bookNumber),
                    startChapter: p.startChapter,
                    startVerse: p.startVerse,
                    endChapter: p.endChapter,
                    endVerse: p.endVerse,
                    displayTitle: p.displayTitle,
                    estimatedMinutes: p.estimatedMinutes,
                    status: status
                )
            }
            let dayStatus = ReadingPlanEngine.computeDayStatus(fromPassageStatuses: pStates.map(\.status))
            return DailyAssignmentState(
                planId: plan.id,
                dayNumber: row.dayNumber,
                monthNumber: row.monthNumber,
                dayOfMonth: row.dayOfMonth,
                scheduledDate: SimpleCalendarDate.from(epochDay: row.scheduledEpochDay),
                chapters: chs,
                passages: pStates,
                dayStatus: dayStatus,
                summaryTitle: row.summaryTitle,
                estimatedMinutes: row.estimatedMinutes,
                encouragementNote: row.encouragementNote
            )
        }

        let zone = prefs.selectedTimeZoneId.isEmpty ? plan.timeZoneId : prefs.selectedTimeZoneId
        let today = SimpleCalendarDate.today(timeZoneIdentifier: zone)
        let currentCalendarDay = ReadingPlanEngine.resolveCurrentScheduledDay(
            assignments: assignments.map {
                ScheduledDayPlan(
                    dayNumber: $0.dayNumber,
                    monthNumber: $0.monthNumber,
                    dayOfMonth: $0.dayOfMonth,
                    scheduledDate: $0.scheduledDate,
                    chapters: $0.chapters,
                    passages: $0.passages.map(\.asPassageRange),
                    summaryTitle: $0.summaryTitle,
                    estimatedMinutes: $0.estimatedMinutes,
                    encouragementNote: $0.encouragementNote
                )
            },
            today: today
        )

        let activeReadingDay: DailyAssignmentState?
        if plan.catchUpMode == .flexible {
            activeReadingDay = assignments.first(where: { $0.dayStatus != .completed }) ?? assignments.last
        } else {
            activeReadingDay = assignments.first(where: { $0.dayNumber == currentCalendarDay }) ?? assignments.last
        }

        let missedDays = assignments.filter { $0.dayNumber < currentCalendarDay && $0.dayStatus != .completed }
        let missedChapterSet = Set(
            missedDays.flatMap(\.chapters).filter { chapterProgress[$0.id]?.status != .completed }.map(\.id)
        )

        let allPassages = assignments.flatMap(\.passages)
        let completedPassagesCount = allPassages.filter { $0.status == .completed }.count
        let totalPassagesCount = allPassages.count
        let ntPassages = allPassages.filter { $0.section == .nt }
        let otPassages = allPassages.filter { $0.section == .ot }

        let completedChaptersSet = Set(
            chapterProgress.values.filter { $0.status == .completed }.map { "\($0.bookNumber):\($0.chapterNumber)" }
        )
        let completedChaptersCount = completedChaptersSet.count
        let remainingChapters = max(0, CanonicalBibleCatalog.totalChapters - completedChaptersCount)

        let pct: Double
        if plan.planType == .oneYearStudyGuide && totalPassagesCount > 0 {
            pct = (Double(completedPassagesCount) / Double(totalPassagesCount)) * 100.0
        } else {
            pct = (Double(completedChaptersCount) / Double(CanonicalBibleCatalog.totalChapters)) * 100.0
        }

        let completedBooksCount = CanonicalBibleCatalog.books.filter { book in
            (1...book.chapterCount).allSatisfy { ch in
                completedChaptersSet.contains("\(book.bookNumber):\(ch)")
            }
        }.count

        var streak = 0
        var cursor = currentCalendarDay
        if let todayAssignment = assignments.first(where: { $0.dayNumber == cursor }),
           todayAssignment.dayStatus != .completed {
            cursor -= 1
        }
        while cursor >= 1 {
            if let day = assignments.first(where: { $0.dayNumber == cursor }),
               day.dayStatus == .completed {
                streak += 1
                cursor -= 1
            } else {
                break
            }
        }

        let monthNames = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"]
        let monthShort = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let studyMonths: [StudyMonthSummary] = (1...12).compactMap { mNum in
            let monthDays = assignments.filter { $0.monthNumber == mNum }
            guard !monthDays.isEmpty else { return nil }
            let portions = monthDays.flatMap(\.passages)
            return StudyMonthSummary(
                monthNumber: mNum,
                monthName: monthNames[mNum - 1],
                shortName: monthShort[mNum - 1],
                days: monthDays,
                completedPortions: portions.filter { $0.status == .completed }.count,
                totalPortions: portions.count,
                completedDays: monthDays.filter { $0.dayStatus == .completed }.count
            )
        }

        let byYearMonth = Dictionary(grouping: assignments) { day -> String in
            String(format: "%04d-%02d", day.scheduledDate.year, day.scheduledDate.month)
        }
        let monthlyProgress: [MonthlyProgressItem] = byYearMonth.keys.sorted().compactMap { key in
            guard let list = byYearMonth[key], let first = list.first else { return nil }
            return MonthlyProgressItem(
                year: first.scheduledDate.year,
                month: first.scheduledDate.month,
                label: monthShort[max(0, min(11, first.scheduledDate.month - 1))],
                completedDays: list.filter { $0.dayStatus == .completed }.count,
                totalDays: list.count
            )
        }

        func countCompleted(_ range: ClosedRange<Int>) -> (done: Int, total: Int) {
            let total = range.reduce(0) { $0 + (CanonicalBibleCatalog.book(number: $1)?.chapterCount ?? 0) }
            let done = range.reduce(0) { sum, b in
                let chs = CanonicalBibleCatalog.book(number: b)?.chapterCount ?? 0
                return sum + (1...chs).filter { completedChaptersSet.contains("\(b):\($0)") }.count
            }
            return (done, total)
        }

        let mPent = countCompleted(1...5)
        let mGospels = countCompleted(40...43)
        let mPsalms = countCompleted(19...19)
        let mNT = countCompleted(40...66)
        let milestones = [
            MilestoneItem(title: "The Pentateuch", subtitle: "Genesis – Deuteronomy", completedChapters: mPent.done, totalChapters: mPent.total),
            MilestoneItem(title: "Psalms", subtitle: "150 Songs of Worship & Prayer", completedChapters: mPsalms.done, totalChapters: mPsalms.total),
            MilestoneItem(title: "The Four Gospels", subtitle: "Matthew, Mark, Luke & John", completedChapters: mGospels.done, totalChapters: mGospels.total),
            MilestoneItem(title: "New Testament", subtitle: "All 27 Books", completedChapters: mNT.done, totalChapters: mNT.total)
        ]

        let isBibleCompleted = (totalPassagesCount > 0 && completedPassagesCount >= totalPassagesCount)
            || completedChaptersCount >= CanonicalBibleCatalog.totalChapters

        _ = db
        return JourneyDashboardState(
            plan: plan,
            assignments: assignments,
            studyMonths: studyMonths,
            currentCalendarDay: currentCalendarDay,
            activeReadingDay: activeReadingDay,
            missedDays: missedDays,
            outstandingMissedChaptersCount: missedChapterSet.count,
            completedPassagesCount: completedPassagesCount,
            totalPassagesCount: totalPassagesCount,
            ntCompletedCount: ntPassages.filter { $0.status == .completed }.count,
            ntTotalCount: ntPassages.count,
            otCompletedCount: otPassages.filter { $0.status == .completed }.count,
            otTotalCount: otPassages.count,
            completedChaptersCount: completedChaptersCount,
            remainingChaptersCount: remainingChapters,
            annualCompletionPercent: pct,
            completedBooksCount: completedBooksCount,
            currentStreakDays: streak,
            monthlyProgress: monthlyProgress,
            milestones: milestones,
            isBibleCompleted: isBibleCompleted
        )
    }

    // MARK: - Bookmarks, Highlights & Journal

    public func fetchBookmarks() throws -> [BookmarkRecord] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "SELECT id, book_number, chapter_number, verse_number, label, note, created_at_ms FROM bookmarks ORDER BY created_at_ms DESC",
            -1, &stmt, nil
        ) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        var list: [BookmarkRecord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            list.append(
                BookmarkRecord(
                    id: sqlite3_column_int64(stmt, 0),
                    bookNumber: Int(sqlite3_column_int(stmt, 1)),
                    chapterNumber: Int(sqlite3_column_int(stmt, 2)),
                    verseNumber: Int(sqlite3_column_int(stmt, 3)),
                    label: colString(stmt, 4),
                    note: colString(stmt, 5),
                    createdAtEpochMs: sqlite3_column_int64(stmt, 6)
                )
            )
        }
        return list
    }

    public func toggleBookmark(bookNumber: Int, chapterNumber: Int, verseNumber: Int, label: String, note: String = "") throws -> Bool {
        let db = try openIfNeeded()
        var qStmt: OpaquePointer?
        if sqlite3_prepare_v2(
            db,
            "SELECT id FROM bookmarks WHERE book_number = ? AND chapter_number = ? AND verse_number = ?",
            -1, &qStmt, nil
        ) == SQLITE_OK {
            defer { sqlite3_finalize(qStmt) }
            sqlite3_bind_int(qStmt, 1, Int32(bookNumber))
            sqlite3_bind_int(qStmt, 2, Int32(chapterNumber))
            sqlite3_bind_int(qStmt, 3, Int32(verseNumber))
            if sqlite3_step(qStmt) == SQLITE_ROW {
                let id = sqlite3_column_int64(qStmt, 0)
                try deleteBookmark(id: id)
                return false
            }
        }
        var iStmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "INSERT INTO bookmarks (book_number, chapter_number, verse_number, label, note, created_at_ms) VALUES (?, ?, ?, ?, ?, ?)",
            -1, &iStmt, nil
        ) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(iStmt) }
        sqlite3_bind_int(iStmt, 1, Int32(bookNumber))
        sqlite3_bind_int(iStmt, 2, Int32(chapterNumber))
        sqlite3_bind_int(iStmt, 3, Int32(verseNumber))
        sqlite3_bind_text(iStmt, 4, label, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_text(iStmt, 5, note, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_int64(iStmt, 6, Int64(Date().timeIntervalSince1970 * 1000))
        guard sqlite3_step(iStmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        return true
    }

    public func deleteBookmark(id: Int64) throws {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "DELETE FROM bookmarks WHERE id = ?", -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, id)
        sqlite3_step(stmt)
    }

    public func fetchHighlights() throws -> [HighlightRecord] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "SELECT id, book_number, chapter_number, verse_number, color_hex, color_name, created_at_ms FROM highlights ORDER BY created_at_ms DESC",
            -1, &stmt, nil
        ) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        var list: [HighlightRecord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            list.append(
                HighlightRecord(
                    id: sqlite3_column_int64(stmt, 0),
                    bookNumber: Int(sqlite3_column_int(stmt, 1)),
                    chapterNumber: Int(sqlite3_column_int(stmt, 2)),
                    verseNumber: Int(sqlite3_column_int(stmt, 3)),
                    colorHex: sqlite3_column_int64(stmt, 4),
                    colorName: colString(stmt, 5),
                    createdAtEpochMs: sqlite3_column_int64(stmt, 6)
                )
            )
        }
        return list
    }

    public func setHighlight(bookNumber: Int, chapterNumber: Int, verseNumber: Int, colorHex: Int64, colorName: String) throws {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            """
            INSERT INTO highlights (book_number, chapter_number, verse_number, color_hex, color_name, created_at_ms)
            VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(book_number, chapter_number, verse_number) DO UPDATE SET
              color_hex = excluded.color_hex,
              color_name = excluded.color_name,
              created_at_ms = excluded.created_at_ms
            """,
            -1, &stmt, nil
        ) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int(stmt, 1, Int32(bookNumber))
        sqlite3_bind_int(stmt, 2, Int32(chapterNumber))
        sqlite3_bind_int(stmt, 3, Int32(verseNumber))
        sqlite3_bind_int64(stmt, 4, colorHex)
        sqlite3_bind_text(stmt, 5, colorName, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_int64(stmt, 6, Int64(Date().timeIntervalSince1970 * 1000))
        sqlite3_step(stmt)
    }

    public func removeHighlight(bookNumber: Int, chapterNumber: Int, verseNumber: Int) throws {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "DELETE FROM highlights WHERE book_number = ? AND chapter_number = ? AND verse_number = ?",
            -1, &stmt, nil
        ) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int(stmt, 1, Int32(bookNumber))
        sqlite3_bind_int(stmt, 2, Int32(chapterNumber))
        sqlite3_bind_int(stmt, 3, Int32(verseNumber))
        sqlite3_step(stmt)
    }

    public func fetchJournalEntries(searchQuery: String = "") throws -> [JournalEntryRecord] {
        let db = try openIfNeeded()
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        var stmt: OpaquePointer?
        if trimmed.isEmpty {
            guard sqlite3_prepare_v2(
                db,
                "SELECT id, title, prompt_used, content, book_number, chapter_number, verse_number, reading_day_number, reference_label, created_at_ms, updated_at_ms FROM journal_entries ORDER BY updated_at_ms DESC",
                -1, &stmt, nil
            ) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
        } else {
            guard sqlite3_prepare_v2(
                db,
                """
                SELECT id, title, prompt_used, content, book_number, chapter_number, verse_number, reading_day_number, reference_label, created_at_ms, updated_at_ms
                FROM journal_entries
                WHERE title LIKE ? OR content LIKE ? OR reference_label LIKE ?
                ORDER BY updated_at_ms DESC
                """,
                -1, &stmt, nil
            ) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            let pat = "%\(trimmed)%"
            sqlite3_bind_text(stmt, 1, pat, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 2, pat, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 3, pat, -1, SQLITE_TRANSIENT_USER)
        }
        defer { sqlite3_finalize(stmt) }
        var list: [JournalEntryRecord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            list.append(
                JournalEntryRecord(
                    id: sqlite3_column_int64(stmt, 0),
                    title: colString(stmt, 1),
                    promptUsed: colString(stmt, 2),
                    content: colString(stmt, 3),
                    bookNumber: colNullableInt(stmt, 4),
                    chapterNumber: colNullableInt(stmt, 5),
                    verseNumber: colNullableInt(stmt, 6),
                    readingDayNumber: colNullableInt(stmt, 7),
                    referenceLabel: colString(stmt, 8),
                    createdAtEpochMs: sqlite3_column_int64(stmt, 9),
                    updatedAtEpochMs: sqlite3_column_int64(stmt, 10)
                )
            )
        }
        return list
    }

    public func saveJournalEntry(
        id: Int64?,
        title: String,
        promptUsed: String,
        content: String,
        bookNumber: Int? = nil,
        chapterNumber: Int? = nil,
        verseNumber: Int? = nil,
        readingDayNumber: Int? = nil,
        referenceLabel: String
    ) throws {
        let db = try openIfNeeded()
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        if let id, id > 0 {
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(
                db,
                """
                UPDATE journal_entries
                SET title = ?, prompt_used = ?, content = ?, book_number = ?, chapter_number = ?, verse_number = ?, reading_day_number = ?, reference_label = ?, updated_at_ms = ?
                WHERE id = ?
                """,
                -1, &stmt, nil
            ) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, title, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 2, promptUsed, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 3, content, -1, SQLITE_TRANSIENT_USER)
            bindOptionalInt(stmt, 4, bookNumber)
            bindOptionalInt(stmt, 5, chapterNumber)
            bindOptionalInt(stmt, 6, verseNumber)
            bindOptionalInt(stmt, 7, readingDayNumber)
            sqlite3_bind_text(stmt, 8, referenceLabel, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_int64(stmt, 9, nowMs)
            sqlite3_bind_int64(stmt, 10, id)
            sqlite3_step(stmt)
        } else {
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(
                db,
                """
                INSERT INTO journal_entries
                (title, prompt_used, content, book_number, chapter_number, verse_number, reading_day_number, reference_label, created_at_ms, updated_at_ms)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                -1, &stmt, nil
            ) == SQLITE_OK else {
                throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, title, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 2, promptUsed, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_text(stmt, 3, content, -1, SQLITE_TRANSIENT_USER)
            bindOptionalInt(stmt, 4, bookNumber)
            bindOptionalInt(stmt, 5, chapterNumber)
            bindOptionalInt(stmt, 6, verseNumber)
            bindOptionalInt(stmt, 7, readingDayNumber)
            sqlite3_bind_text(stmt, 8, referenceLabel, -1, SQLITE_TRANSIENT_USER)
            sqlite3_bind_int64(stmt, 9, nowMs)
            sqlite3_bind_int64(stmt, 10, nowMs)
            sqlite3_step(stmt)
        }
    }

    public func deleteJournalEntry(id: Int64) throws {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "DELETE FROM journal_entries WHERE id = ?", -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, id)
        sqlite3_step(stmt)
    }

    public func restoreUserContent(
        chapterProgress: [ChapterReadingProgressRecord],
        passageProgress: [PassageReadingProgressRecord],
        bookmarks: [BookmarkRecord],
        highlights: [HighlightRecord],
        journalEntries: [JournalEntryRecord]
    ) throws {
        guard let plan = try fetchActivePlanMeta() else { return }
        let db = try openIfNeeded()
        try exec(db, sql: "BEGIN TRANSACTION;")
        do {
            try exec(db, sql: "DELETE FROM reading_progress; DELETE FROM passage_progress; DELETE FROM bookmarks; DELETE FROM highlights; DELETE FROM journal_entries;")
            for item in chapterProgress {
                try upsertChapterProgressRow(db: db, planId: plan.id, record: item)
            }
            for item in passageProgress {
                try upsertPassageProgressRow(db: db, planId: plan.id, record: item)
            }
            for bm in bookmarks {
                _ = try toggleBookmark(
                    bookNumber: bm.bookNumber,
                    chapterNumber: bm.chapterNumber,
                    verseNumber: bm.verseNumber,
                    label: bm.label,
                    note: bm.note
                )
            }
            for hl in highlights {
                try setHighlight(
                    bookNumber: hl.bookNumber,
                    chapterNumber: hl.chapterNumber,
                    verseNumber: hl.verseNumber,
                    colorHex: hl.colorHex,
                    colorName: hl.colorName
                )
            }
            for je in journalEntries {
                try saveJournalEntry(
                    id: nil,
                    title: je.title,
                    promptUsed: je.promptUsed,
                    content: je.content,
                    bookNumber: je.bookNumber,
                    chapterNumber: je.chapterNumber,
                    verseNumber: je.verseNumber,
                    readingDayNumber: je.readingDayNumber,
                    referenceLabel: je.referenceLabel
                )
            }
            try exec(db, sql: "COMMIT;")
        } catch {
            try? exec(db, sql: "ROLLBACK;")
            throw error
        }
    }

    // MARK: - Private SQLite Helpers

    private struct RawAssignmentRow {
        let dayNumber: Int
        let monthNumber: Int
        let dayOfMonth: Int
        let scheduledEpochDay: Int64
        let summaryTitle: String
        let estimatedMinutes: Int
        let encouragementNote: String
    }

    private struct RawPassageRow {
        let dayNumber: Int
        let sectionIndex: Int
        let sectionLabel: String
        let bookNumber: Int
        let startChapter: Int
        let startVerse: Int?
        let endChapter: Int
        let endVerse: Int?
        let displayTitle: String
        let estimatedMinutes: Int
    }

    public func fetchActivePlanMeta() throws -> ActivePlanMeta? {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = "SELECT id, name, plan_type, start_date_epoch_day, catch_up_mode, time_zone_id FROM reading_plans WHERE is_active = 1 LIMIT 1"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return ActivePlanMeta(
            id: sqlite3_column_int64(stmt, 0),
            name: colString(stmt, 1),
            planType: ReadingPlanType(rawValue: colString(stmt, 2)) ?? .oneYearStudyGuide,
            startDate: SimpleCalendarDate.from(epochDay: sqlite3_column_int64(stmt, 3)),
            catchUpMode: CatchUpMode(rawValue: colString(stmt, 4)) ?? .standard,
            timeZoneId: colString(stmt, 5)
        )
    }

    private func fetchAssignments(planId: Int64) throws -> [RawAssignmentRow] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = "SELECT day_number, month_number, day_of_month, scheduled_epoch_day, summary_title, estimated_minutes, encouragement_note FROM reading_assignments WHERE plan_id = ? ORDER BY day_number ASC"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        var list: [RawAssignmentRow] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            list.append(
                RawAssignmentRow(
                    dayNumber: Int(sqlite3_column_int(stmt, 0)),
                    monthNumber: Int(sqlite3_column_int(stmt, 1)),
                    dayOfMonth: Int(sqlite3_column_int(stmt, 2)),
                    scheduledEpochDay: sqlite3_column_int64(stmt, 3),
                    summaryTitle: colString(stmt, 4),
                    estimatedMinutes: Int(sqlite3_column_int(stmt, 5)),
                    encouragementNote: colString(stmt, 6)
                )
            )
        }
        return list
    }

    private func fetchAssignmentChapters(planId: Int64) throws -> [Int: [ChapterRef]] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = "SELECT day_number, book_number, chapter_number FROM reading_assignment_chapters WHERE plan_id = ? ORDER BY day_number ASC, order_index ASC"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        var grouped: [Int: [ChapterRef]] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let day = Int(sqlite3_column_int(stmt, 0))
            let bNum = Int(sqlite3_column_int(stmt, 1))
            let chNum = Int(sqlite3_column_int(stmt, 2))
            grouped[day, default: []].append(
                ChapterRef(
                    bookNumber: bNum,
                    bookName: CanonicalBibleCatalog.bookName(number: bNum),
                    chapterNumber: chNum
                )
            )
        }
        return grouped
    }

    private func fetchPassages(planId: Int64) throws -> [RawPassageRow] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = """
        SELECT day_number, section_index, section_label, book_number, start_chapter, start_verse, end_chapter, end_verse, display_title, estimated_minutes
        FROM reading_passages
        WHERE plan_id = ?
        ORDER BY day_number ASC, section_index ASC
        """
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        var rows: [RawPassageRow] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append(
                RawPassageRow(
                    dayNumber: Int(sqlite3_column_int(stmt, 0)),
                    sectionIndex: Int(sqlite3_column_int(stmt, 1)),
                    sectionLabel: colString(stmt, 2),
                    bookNumber: Int(sqlite3_column_int(stmt, 3)),
                    startChapter: Int(sqlite3_column_int(stmt, 4)),
                    startVerse: colNullableInt(stmt, 5),
                    endChapter: Int(sqlite3_column_int(stmt, 6)),
                    endVerse: colNullableInt(stmt, 7),
                    displayTitle: colString(stmt, 8),
                    estimatedMinutes: Int(sqlite3_column_int(stmt, 9))
                )
            )
        }
        return rows
    }

    private func fetchPassagesGrouped(planId: Int64) throws -> [Int: [RawPassageRow]] {
        Dictionary(grouping: try fetchPassages(planId: planId), by: \.dayNumber)
    }

    private func fetchChapterProgress(planId: Int64) throws -> [String: ChapterReadingProgressRecord] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = "SELECT book_number, chapter_number, status, last_read_verse, scroll_offset, completed_at_ms FROM reading_progress WHERE plan_id = ?"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        var map: [String: ChapterReadingProgressRecord] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let rec = ChapterReadingProgressRecord(
                bookNumber: Int(sqlite3_column_int(stmt, 0)),
                chapterNumber: Int(sqlite3_column_int(stmt, 1)),
                status: ReadingStatus(rawValue: colString(stmt, 2)) ?? .notStarted,
                lastReadVerse: Int(sqlite3_column_int(stmt, 3)),
                scrollOffset: Int(sqlite3_column_int(stmt, 4)),
                completedAtEpochMs: colNullableInt64(stmt, 5)
            )
            map["\(rec.bookNumber):\(rec.chapterNumber)"] = rec
        }
        return map
    }

    private func fetchPassageProgress(planId: Int64) throws -> [String: PassageReadingProgressRecord] {
        let db = try openIfNeeded()
        var stmt: OpaquePointer?
        let sql = "SELECT day_number, section_index, status, last_read_chapter, last_read_verse, scroll_offset, completed_at_ms FROM passage_progress WHERE plan_id = ?"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        var map: [String: PassageReadingProgressRecord] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let rec = PassageReadingProgressRecord(
                dayNumber: Int(sqlite3_column_int(stmt, 0)),
                sectionIndex: Int(sqlite3_column_int(stmt, 1)),
                status: ReadingStatus(rawValue: colString(stmt, 2)) ?? .notStarted,
                lastReadChapter: Int(sqlite3_column_int(stmt, 3)),
                lastReadVerse: Int(sqlite3_column_int(stmt, 4)),
                scrollOffset: Int(sqlite3_column_int(stmt, 5)),
                completedAtEpochMs: colNullableInt64(stmt, 6)
            )
            map["\(rec.dayNumber):\(rec.sectionIndex)"] = rec
        }
        return map
    }

    private func upsertChapterProgressRow(
        db: OpaquePointer,
        planId: Int64,
        record: ChapterReadingProgressRecord
    ) throws {
        var stmt: OpaquePointer?
        let sql = """
        INSERT INTO reading_progress (plan_id, book_number, chapter_number, status, last_read_verse, scroll_offset, completed_at_ms)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(plan_id, book_number, chapter_number) DO UPDATE SET
          status = excluded.status,
          last_read_verse = excluded.last_read_verse,
          scroll_offset = excluded.scroll_offset,
          completed_at_ms = excluded.completed_at_ms
        """
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        sqlite3_bind_int(stmt, 2, Int32(record.bookNumber))
        sqlite3_bind_int(stmt, 3, Int32(record.chapterNumber))
        sqlite3_bind_text(stmt, 4, record.status.rawValue, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_int(stmt, 5, Int32(record.lastReadVerse))
        sqlite3_bind_int(stmt, 6, Int32(record.scrollOffset))
        if let completed = record.completedAtEpochMs {
            sqlite3_bind_int64(stmt, 7, completed)
        } else {
            sqlite3_bind_null(stmt, 7)
        }
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
    }

    private func upsertPassageProgressRow(
        db: OpaquePointer,
        planId: Int64,
        record: PassageReadingProgressRecord
    ) throws {
        var stmt: OpaquePointer?
        let sql = """
        INSERT INTO passage_progress (plan_id, day_number, section_index, status, last_read_chapter, last_read_verse, scroll_offset, completed_at_ms)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(plan_id, day_number, section_index) DO UPDATE SET
          status = excluded.status,
          last_read_chapter = excluded.last_read_chapter,
          last_read_verse = excluded.last_read_verse,
          scroll_offset = excluded.scroll_offset,
          completed_at_ms = excluded.completed_at_ms
        """
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, planId)
        sqlite3_bind_int(stmt, 2, Int32(record.dayNumber))
        sqlite3_bind_int(stmt, 3, Int32(record.sectionIndex))
        sqlite3_bind_text(stmt, 4, record.status.rawValue, -1, SQLITE_TRANSIENT_USER)
        sqlite3_bind_int(stmt, 5, Int32(record.lastReadChapter))
        sqlite3_bind_int(stmt, 6, Int32(record.lastReadVerse))
        sqlite3_bind_int(stmt, 7, Int32(record.scrollOffset))
        if let completed = record.completedAtEpochMs {
            sqlite3_bind_int64(stmt, 8, completed)
        } else {
            sqlite3_bind_null(stmt, 8)
        }
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
    }

    private func execDeleteInt64Int(db: OpaquePointer, sql: String, arg1: Int64, arg2: Int) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw BibleDatabaseError.sqliteFailure(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, arg1)
        sqlite3_bind_int(stmt, 2, Int32(arg2))
        sqlite3_step(stmt)
    }

    private func exec(_ db: OpaquePointer, sql: String) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errMsg) != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? "SQLite exec error"
            if let errMsg { sqlite3_free(errMsg) }
            throw BibleDatabaseError.sqliteFailure(msg)
        }
    }

    private func colString(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let ptr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: ptr)
    }

    private func colNullableInt(_ stmt: OpaquePointer?, _ index: Int32) -> Int? {
        sqlite3_column_type(stmt, index) == SQLITE_NULL ? nil : Int(sqlite3_column_int(stmt, index))
    }

    private func colNullableInt64(_ stmt: OpaquePointer?, _ index: Int32) -> Int64? {
        sqlite3_column_type(stmt, index) == SQLITE_NULL ? nil : sqlite3_column_int64(stmt, index)
    }

    private func bindOptionalInt(_ stmt: OpaquePointer?, _ index: Int32, _ value: Int?) {
        if let value {
            sqlite3_bind_int(stmt, index, Int32(value))
        } else {
            sqlite3_bind_null(stmt, index)
        }
    }
}
