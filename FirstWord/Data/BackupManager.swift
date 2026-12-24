import Foundation

public struct BackupPreferencesPayload: Codable, Sendable {
    public var preferredTranslationId: String
    public var themeMode: String
    public var readerFontSizeSp: Float
    public var readerLineSpacing: Float
    public var readerUseSerif: Bool
    public var audioSpeechRate: Float
    public var audioPitch: Float
    public var selectedTimeZoneId: String
}

public struct BackupPlanPayload: Codable, Sendable {
    public var planType: String
    public var startDateEpochDay: Int64
    public var catchUpMode: String
    public var timeZoneId: String
}

public struct BackupProgressItemPayload: Codable, Sendable {
    public var bookNumber: Int
    public var chapterNumber: Int
    public var status: String
    public var lastReadVerse: Int
    public var scrollOffset: Int
    public var completedAtEpochMs: Int64?
}

public struct BackupPassageProgressItemPayload: Codable, Sendable {
    public var dayNumber: Int
    public var sectionIndex: Int
    public var status: String
    public var lastReadChapter: Int
    public var lastReadVerse: Int
    public var scrollOffset: Int
    public var completedAtEpochMs: Int64?
}

public struct BackupBookmarkPayload: Codable, Sendable {
    public var bookNumber: Int
    public var chapterNumber: Int
    public var verseNumber: Int
    public var label: String
    public var note: String
    public var createdAtEpochMs: Int64
}

public struct BackupHighlightPayload: Codable, Sendable {
    public var bookNumber: Int
    public var chapterNumber: Int
    public var verseNumber: Int
    public var colorHex: Int64
    public var colorName: String
    public var createdAtEpochMs: Int64
}

public struct BackupJournalEntryPayload: Codable, Sendable {
    public var title: String
    public var promptUsed: String
    public var content: String
    public var bookNumber: Int?
    public var chapterNumber: Int?
    public var verseNumber: Int?
    public var readingDayNumber: Int?
    public var referenceLabel: String
    public var createdAtEpochMs: Int64
    public var updatedAtEpochMs: Int64
}

public struct BackupReminderPayload: Codable, Sendable {
    public var isEnabled: Bool
    public var hour: Int
    public var minute: Int
    public var timeZoneId: String
    public var persistentNotification: Bool
    public var showVersePreview: Bool
}

public struct BackupWallpaperPayload: Codable, Sendable {
    public var isEnabled: Bool
    public var hasUserConsent: Bool
    public var templateId: String
    public var fontStyle: String
    public var fontSizeScale: Float
    public var textAlignment: String
    public var excerptLength: String
    public var backgroundOpacity: Float
    public var showBranding: Bool
    public var showDate: Bool
    public var targetLockScreenOnly: Bool
}

public struct FirstWordBackupPayload: Codable, Sendable {
    public var schemaVersion: Int = 2
    public var exportedAtEpochMs: Int64
    public var preferences: BackupPreferencesPayload
    public var activePlan: BackupPlanPayload?
    public var progress: [BackupProgressItemPayload]
    public var passageProgress: [BackupPassageProgressItemPayload] = []
    public var bookmarks: [BackupBookmarkPayload]
    public var highlights: [BackupHighlightPayload]
    public var journalEntries: [BackupJournalEntryPayload]
    public var reminder: BackupReminderPayload?
    public var wallpaper: BackupWallpaperPayload?
}

public enum BackupManager {
    public static let guidedJournalPrompts: [String] = [
        "What stood out to me today?",
        "What have I learned about God?",
        "What is this passage teaching me?",
        "How can I apply this Scripture?",
        "What would I like to pray about?"
    ]

    public static func exportBackupData() async throws -> Data {
        let userDB = UserDatabase.shared
        let prefs = try await userDB.loadUserPreferences()
        let plan = try await userDB.fetchActivePlanMeta()
        let chProgress = try await userDB.fetchChapterProgressMap().values
        let passProgress = try await userDB.fetchPassageProgressMap().values
        let bookmarks = try await userDB.fetchBookmarks()
        let highlights = try await userDB.fetchHighlights()
        let journal = try await userDB.fetchJournalEntries()
        let reminder = try await userDB.loadReminderPreferences()
        let wallpaper = try await userDB.loadWallpaperPreferences()

        let payload = FirstWordBackupPayload(
            schemaVersion: 2,
            exportedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000),
            preferences: BackupPreferencesPayload(
                preferredTranslationId: prefs.preferredTranslationId,
                themeMode: prefs.themeMode.rawValue,
                readerFontSizeSp: Float(prefs.readerFontSizePt),
                readerLineSpacing: Float(prefs.readerLineSpacing),
                readerUseSerif: prefs.readerUseSerif,
                audioSpeechRate: prefs.audioSpeechRate,
                audioPitch: prefs.audioPitch,
                selectedTimeZoneId: prefs.selectedTimeZoneId
            ),
            activePlan: plan.map {
                BackupPlanPayload(
                    planType: $0.planType.rawValue,
                    startDateEpochDay: $0.startDate.epochDay,
                    catchUpMode: $0.catchUpMode.rawValue,
                    timeZoneId: $0.timeZoneId
                )
            },
            progress: chProgress.map {
                BackupProgressItemPayload(
                    bookNumber: $0.bookNumber,
                    chapterNumber: $0.chapterNumber,
                    status: $0.status.rawValue,
                    lastReadVerse: $0.lastReadVerse,
                    scrollOffset: $0.scrollOffset,
                    completedAtEpochMs: $0.completedAtEpochMs
                )
            },
            passageProgress: passProgress.map {
                BackupPassageProgressItemPayload(
                    dayNumber: $0.dayNumber,
                    sectionIndex: $0.sectionIndex,
                    status: $0.status.rawValue,
                    lastReadChapter: $0.lastReadChapter,
                    lastReadVerse: $0.lastReadVerse,
                    scrollOffset: $0.scrollOffset,
                    completedAtEpochMs: $0.completedAtEpochMs
                )
            },
            bookmarks: bookmarks.map {
                BackupBookmarkPayload(
                    bookNumber: $0.bookNumber,
                    chapterNumber: $0.chapterNumber,
                    verseNumber: $0.verseNumber,
                    label: $0.label,
                    note: $0.note,
                    createdAtEpochMs: $0.createdAtEpochMs
                )
            },
            highlights: highlights.map {
                BackupHighlightPayload(
                    bookNumber: $0.bookNumber,
                    chapterNumber: $0.chapterNumber,
                    verseNumber: $0.verseNumber,
                    colorHex: $0.colorHex,
                    colorName: $0.colorName,
                    createdAtEpochMs: $0.createdAtEpochMs
                )
            },
            journalEntries: journal.map {
                BackupJournalEntryPayload(
                    title: $0.title,
                    promptUsed: $0.promptUsed,
                    content: $0.content,
                    bookNumber: $0.bookNumber,
                    chapterNumber: $0.chapterNumber,
                    verseNumber: $0.verseNumber,
                    readingDayNumber: $0.readingDayNumber,
                    referenceLabel: $0.referenceLabel,
                    createdAtEpochMs: $0.createdAtEpochMs,
                    updatedAtEpochMs: $0.updatedAtEpochMs
                )
            },
            reminder: BackupReminderPayload(
                isEnabled: reminder.isEnabled,
                hour: reminder.hour,
                minute: reminder.minute,
                timeZoneId: reminder.timeZoneId,
                persistentNotification: true,
                showVersePreview: reminder.showVersePreview
            ),
            wallpaper: BackupWallpaperPayload(
                isEnabled: wallpaper.isEnabled,
                hasUserConsent: wallpaper.hasUserConsent,
                templateId: wallpaper.template.rawValue,
                fontStyle: wallpaper.fontStyle.rawValue,
                fontSizeScale: Float(wallpaper.fontSizeScale),
                textAlignment: wallpaper.textAlignment.rawValue,
                excerptLength: wallpaper.excerptLength.rawValue,
                backgroundOpacity: Float(wallpaper.backgroundOpacity),
                showBranding: wallpaper.showBranding,
                showDate: wallpaper.showDate,
                targetLockScreenOnly: true
            )
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(payload)
    }

    public static func restoreBackupData(_ data: Data) async throws {
        let payload = try JSONDecoder().decode(FirstWordBackupPayload.self, from: data)
        let userDB = UserDatabase.shared

        var prefs = UserPreferencesState()
        prefs.onboardingCompleted = true
        prefs.preferredTranslationId = payload.preferences.preferredTranslationId
        prefs.themeMode = AppThemeMode(rawValue: payload.preferences.themeMode) ?? .system
        prefs.readerFontSizePt = Double(payload.preferences.readerFontSizeSp)
        prefs.readerLineSpacing = Double(payload.preferences.readerLineSpacing)
        prefs.readerUseSerif = payload.preferences.readerUseSerif
        prefs.audioSpeechRate = payload.preferences.audioSpeechRate
        prefs.audioPitch = payload.preferences.audioPitch
        prefs.selectedTimeZoneId = payload.preferences.selectedTimeZoneId
        try await userDB.saveUserPreferences(prefs)

        if let plan = payload.activePlan {
            try await userDB.createNewPlan(
                planType: ReadingPlanType(rawValue: plan.planType) ?? .oneYearStudyGuide,
                startDate: SimpleCalendarDate.from(epochDay: plan.startDateEpochDay),
                catchUpMode: CatchUpMode(rawValue: plan.catchUpMode) ?? .standard,
                alignDec31OnLeapYear: false,
                preserveExistingProgress: false
            )
        } else {
            try await userDB.ensureDefaultPlanExists()
        }

        if let r = payload.reminder {
            try await userDB.saveReminderPreferences(
                ReminderPreferencesState(
                    isEnabled: r.isEnabled,
                    hour: r.hour,
                    minute: r.minute,
                    timeZoneId: r.timeZoneId,
                    showVersePreview: r.showVersePreview
                )
            )
        }

        if let w = payload.wallpaper {
            try await userDB.saveWallpaperPreferences(
                WallpaperPreferencesState(
                    isEnabled: w.isEnabled,
                    hasUserConsent: w.hasUserConsent,
                    template: WallpaperTemplate(rawValue: w.templateId) ?? .classicBible,
                    fontStyle: WallpaperFontStyle(rawValue: w.fontStyle) ?? .serif,
                    fontSizeScale: Double(w.fontSizeScale),
                    textAlignment: WallpaperTextAlign(rawValue: w.textAlignment) ?? .center,
                    excerptLength: WallpaperExcerptLength(rawValue: w.excerptLength) ?? .medium,
                    backgroundOpacity: Double(w.backgroundOpacity),
                    showBranding: w.showBranding,
                    showDate: w.showDate
                )
            )
        }

        let chRecords = payload.progress.map {
            ChapterReadingProgressRecord(
                bookNumber: $0.bookNumber,
                chapterNumber: $0.chapterNumber,
                status: ReadingStatus(rawValue: $0.status) ?? .notStarted,
                lastReadVerse: $0.lastReadVerse,
                scrollOffset: $0.scrollOffset,
                completedAtEpochMs: $0.completedAtEpochMs
            )
        }
        let passRecords = payload.passageProgress.map {
            PassageReadingProgressRecord(
                dayNumber: $0.dayNumber,
                sectionIndex: $0.sectionIndex,
                status: ReadingStatus(rawValue: $0.status) ?? .notStarted,
                lastReadChapter: $0.lastReadChapter,
                lastReadVerse: $0.lastReadVerse,
                scrollOffset: $0.scrollOffset,
                completedAtEpochMs: $0.completedAtEpochMs
            )
        }
        let bookmarkRecords = payload.bookmarks.map {
            BookmarkRecord(
                id: 0,
                bookNumber: $0.bookNumber,
                chapterNumber: $0.chapterNumber,
                verseNumber: $0.verseNumber,
                label: $0.label,
                note: $0.note,
                createdAtEpochMs: $0.createdAtEpochMs
            )
        }
        let highlightRecords = payload.highlights.map {
            HighlightRecord(
                id: 0,
                bookNumber: $0.bookNumber,
                chapterNumber: $0.chapterNumber,
                verseNumber: $0.verseNumber,
                colorHex: $0.colorHex,
                colorName: $0.colorName,
                createdAtEpochMs: $0.createdAtEpochMs
            )
        }
        let journalRecords = payload.journalEntries.map {
            JournalEntryRecord(
                id: 0,
                title: $0.title,
                promptUsed: $0.promptUsed,
                content: $0.content,
                bookNumber: $0.bookNumber,
                chapterNumber: $0.chapterNumber,
                verseNumber: $0.verseNumber,
                readingDayNumber: $0.readingDayNumber,
                referenceLabel: $0.referenceLabel,
                createdAtEpochMs: $0.createdAtEpochMs,
                updatedAtEpochMs: $0.updatedAtEpochMs
            )
        }

        try await userDB.restoreUserContent(
            chapterProgress: chRecords,
            passageProgress: passRecords,
            bookmarks: bookmarkRecords,
            highlights: highlightRecords,
            journalEntries: journalRecords
        )
    }

    public static func exportJournalMarkdown() async throws -> String {
        let entries = try await UserDatabase.shared.fetchJournalEntries()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        var lines = [
            "# FIRST WORD — Spiritual Journal",
            "",
            "> Exported privately from this device",
            ""
        ]
        for entry in entries {
            let date = Date(timeIntervalSince1970: Double(entry.updatedAtEpochMs) / 1000.0)
            lines.append("## \(entry.title.isEmpty ? "Reflection" : entry.title)")
            var meta: [String] = [formatter.string(from: date)]
            if !entry.referenceLabel.isEmpty { meta.append(entry.referenceLabel) }
            if let day = entry.readingDayNumber { meta.append(String(format: "Day %03d", day)) }
            lines.append("*\(meta.joined(separator: " • "))*")
            if !entry.promptUsed.isEmpty {
                lines.append("")
                lines.append("**Prompt:** \(entry.promptUsed)")
            }
            lines.append("")
            lines.append(entry.content)
            lines.append("")
            lines.append("---")
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }
}
