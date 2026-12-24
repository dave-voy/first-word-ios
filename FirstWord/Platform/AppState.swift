import Foundation
import Observation
import SwiftUI
import WidgetKit

public enum PrimaryTab: Int, CaseIterable, Identifiable {
    case today = 0
    case bible = 1
    case journey = 2
    case journal = 3
    case settings = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .today: return "Today"
        case .bible: return "Bible"
        case .journey: return "My Journey"
        case .journal: return "Journal"
        case .settings: return "Settings"
        }
    }

    public var iconName: String {
        switch self {
        case .today: return "sun.max.fill"
        case .bible: return "book.closed.fill"
        case .journey: return "calendar"
        case .journal: return "square.and.pencil"
        case .settings: return "gearshape.fill"
        }
    }
}

public struct ReadingRoute: Hashable, Identifiable {
    public let bookNumber: Int
    public let startChapter: Int
    public let startVerse: Int?
    public let endChapter: Int
    public let endVerse: Int?
    public let dayNumber: Int?
    public let sectionIndex: Int?
    public let displayTitle: String
    public let targetVerse: Int?

    public var id: String {
        "\(bookNumber)-\(startChapter):\(startVerse ?? 0)-\(endChapter):\(endVerse ?? 0)-\(dayNumber ?? 0)-\(sectionIndex ?? -1)"
    }

    public static func fromPassage(_ p: PassageAssignmentState) -> ReadingRoute {
        ReadingRoute(
            bookNumber: p.bookNumber,
            startChapter: p.startChapter,
            startVerse: p.startVerse,
            endChapter: p.endChapter,
            endVerse: p.endVerse,
            dayNumber: p.dayNumber,
            sectionIndex: p.sectionIndex,
            displayTitle: p.displayTitle,
            targetVerse: p.startVerse
        )
    }

    public static func chapter(bookNumber: Int, chapterNumber: Int, targetVerse: Int? = nil) -> ReadingRoute {
        ReadingRoute(
            bookNumber: bookNumber,
            startChapter: chapterNumber,
            startVerse: nil,
            endChapter: chapterNumber,
            endVerse: nil,
            dayNumber: nil,
            sectionIndex: nil,
            displayTitle: "\(CanonicalBibleCatalog.bookName(number: bookNumber)) \(chapterNumber)",
            targetVerse: targetVerse
        )
    }
}

@MainActor
@Observable
public final class AppState {
    public var selectedTab: PrimaryTab = .today
    public var isReady = false
    public var activeReadingRoute: ReadingRoute?

    public var preferences = UserPreferencesState()
    public var reminder = ReminderPreferencesState()
    public var wallpaperPrefs = WallpaperPreferencesState()
    public var translations: [BibleTranslationInfo] = []
    public var dashboard: JourneyDashboardState?
    public var bookmarks: [BookmarkRecord] = []
    public var highlights: [HighlightRecord] = []
    public var journalEntries: [JournalEntryRecord] = []
    public var todayLeadExcerpt: String = "Before the world gets your attention, let the Word of God have yours."
    public var notificationStatus = NotificationPermissionStatus(
        authorizationStatus: .notDetermined,
        lockScreenEnabled: false,
        alertsEnabled: false,
        scheduledCount: 0
    )

    public let audioPlayer = ScriptureAudioPlayer()

    public var colorSchemeOverride: ColorScheme? {
        switch preferences.themeMode {
        case .system: return nil
        case .light, .highContrastLight: return .light
        case .dark, .highContrastDark: return .dark
        }
    }

    public var isHighContrast: Bool {
        preferences.themeMode == .highContrastLight || preferences.themeMode == .highContrastDark
    }

    public func bootstrap() async {
        DailyNotificationManager.registerCategories()
        do {
            try await UserDatabase.shared.ensureDefaultPlanExists()
            await reloadAll()
            await DailyNotificationManager.rescheduleUpcomingNotifications()
            isReady = true
        } catch {
            isReady = true
        }
    }

    public func reloadAll() async {
        do {
            let loadedPrefs = try await UserDatabase.shared.loadUserPreferences()
            let loadedReminder = try await UserDatabase.shared.loadReminderPreferences()
            let loadedWall = try await UserDatabase.shared.loadWallpaperPreferences()
            let installed = try await BibleDatabase.shared.listInstalledTranslations()
            let dash = try await UserDatabase.shared.loadJourneyDashboard()
            let bms = try await UserDatabase.shared.fetchBookmarks()
            let hls = try await UserDatabase.shared.fetchHighlights()
            let entries = try await UserDatabase.shared.fetchJournalEntries()
            let notifStatus = await DailyNotificationManager.inspectStatus()

            self.preferences = loadedPrefs
            self.reminder = loadedReminder
            self.wallpaperPrefs = loadedWall
            self.translations = installed
            self.dashboard = dash
            self.bookmarks = bms
            self.highlights = hls
            self.journalEntries = entries
            self.notificationStatus = notifStatus

            var leadText = "Your Word for today is waiting."
            if let day = dash.activeReadingDay, let first = day.passages.first {
                let chs = try? await BibleDatabase.shared.passageChapters(
                    translationId: loadedPrefs.preferredTranslationId,
                    passage: first.asPassageRange
                )
                if let v = chs?.first?.verses.first {
                    leadText = v.text
                }
            }
            self.todayLeadExcerpt = leadText
            syncWidgetSnapshot(dash: dash, prefs: loadedPrefs, leadText: leadText)
        } catch {
            // Preserve last known state cleanly
        }
    }

    public func completeOnboarding(
        translationId: String,
        planType: ReadingPlanType,
        startDate: SimpleCalendarDate,
        enableReminder: Bool,
        reminderHour: Int,
        reminderMinute: Int
    ) async {
        var newPrefs = preferences
        newPrefs.preferredTranslationId = translationId
        newPrefs.onboardingCompleted = true
        newPrefs.selectedTimeZoneId = TimeZone.current.identifier
        try? await UserDatabase.shared.saveUserPreferences(newPrefs)

        try? await UserDatabase.shared.createNewPlan(
            planType: planType,
            startDate: startDate,
            catchUpMode: .standard,
            alignDec31OnLeapYear: false,
            preserveExistingProgress: false
        )

        var rem = reminder
        rem.hour = reminderHour
        rem.minute = reminderMinute
        rem.timeZoneId = TimeZone.current.identifier
        if enableReminder {
            let granted = await DailyNotificationManager.requestPermission()
            rem.isEnabled = granted
        } else {
            rem.isEnabled = false
        }
        try? await UserDatabase.shared.saveReminderPreferences(rem)
        await reloadAll()
        await DailyNotificationManager.rescheduleUpcomingNotifications()
    }

    public func togglePassageCompletion(dayNumber: Int, sectionIndex: Int) async {
        _ = try? await UserDatabase.shared.togglePassageCompleted(dayNumber: dayNumber, sectionIndex: sectionIndex)
        await reloadAll()
        await DailyNotificationManager.rescheduleUpcomingNotifications()
    }

    public func setPassageCompleted(dayNumber: Int, sectionIndex: Int, completed: Bool) async {
        try? await UserDatabase.shared.setPassageCompleted(dayNumber: dayNumber, sectionIndex: sectionIndex, completed: completed)
        await reloadAll()
        await DailyNotificationManager.rescheduleUpcomingNotifications()
    }

    public func markPassageOpened(route: ReadingRoute) async {
        if let dayNum = route.dayNumber, let sIdx = route.sectionIndex {
            try? await UserDatabase.shared.markPassageOpened(
                dayNumber: dayNum,
                sectionIndex: sIdx,
                bookNumber: route.bookNumber,
                chapterNumber: route.startChapter
            )
            await reloadAll()
        }
    }

    public func updatePreferences(_ mutate: (inout UserPreferencesState) -> Void) async {
        var updated = preferences
        mutate(&updated)
        preferences = updated
        try? await UserDatabase.shared.saveUserPreferences(updated)
        await reloadAll()
    }

    public func saveReminder(_ updated: ReminderPreferencesState) async {
        reminder = updated
        try? await UserDatabase.shared.saveReminderPreferences(updated)
        await DailyNotificationManager.rescheduleUpcomingNotifications()
        await reloadAll()
    }

    public func saveWallpaperPrefs(_ updated: WallpaperPreferencesState) async {
        wallpaperPrefs = updated
        try? await UserDatabase.shared.saveWallpaperPreferences(updated)
        _ = try? await ScriptureWallpaperRenderer.renderAndPersistLatestPNG(prefs: updated)
    }

    public func setCatchUpMode(_ mode: CatchUpMode) async {
        try? await UserDatabase.shared.updateCatchUpMode(mode)
        await reloadAll()
    }

    public func redistributeMissedNow() async -> String? {
        let msg = try? await UserDatabase.shared.redistributeMissedDays()
        await reloadAll()
        return msg
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == FirstWordSharedConstants.urlScheme else { return }
        let host = url.host?.lowercased() ?? "today"
        if host == "reading" {
            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let params = Dictionary(
                uniqueKeysWithValues: (comps?.queryItems ?? []).compactMap { item in
                    item.value.map { (item.name, $0) }
                }
            )
            if let b = params["book"].flatMap(Int.init),
               let sc = params["sc"].flatMap(Int.init) {
                let ec = params["ec"].flatMap(Int.init) ?? sc
                let sv = params["sv"].flatMap(Int.init)
                let ev = params["ev"].flatMap(Int.init)
                let day = params["day"].flatMap(Int.init)
                let sec = params["section"].flatMap(Int.init)
                let title = params["title"] ?? "\(CanonicalBibleCatalog.bookName(number: b)) \(sc)"
                activeReadingRoute = ReadingRoute(
                    bookNumber: b,
                    startChapter: sc,
                    startVerse: sv,
                    endChapter: ec,
                    endVerse: ev,
                    dayNumber: day,
                    sectionIndex: sec,
                    displayTitle: title,
                    targetVerse: sv
                )
                return
            }
        }
        selectedTab = .today
    }

    private func syncWidgetSnapshot(
        dash: JourneyDashboardState,
        prefs: UserPreferencesState,
        leadText: String
    ) {
        guard let day = dash.activeReadingDay else { return }
        let snap = WidgetDailySnapshot(
            dayNumber: day.dayNumber,
            totalDays: ReadingPlanEngine.totalAnnualDays,
            monthDayLabel: day.scheduledDate.formatted("MMM d"),
            summaryTitle: day.summaryTitle,
            verseExcerpt: leadText,
            translationCode: prefs.preferredTranslationId,
            annualPercent: dash.annualCompletionPercent,
            streakDays: dash.currentStreakDays,
            passages: day.passages.map {
                WidgetPassageSnapshot(
                    sectionIndex: $0.sectionIndex,
                    sectionBadge: $0.section.badge,
                    displayTitle: $0.displayTitle,
                    bookNumber: $0.bookNumber,
                    startChapter: $0.startChapter,
                    startVerse: $0.startVerse,
                    endChapter: $0.endChapter,
                    endVerse: $0.endVerse,
                    isCompleted: $0.status == .completed
                )
            },
            updatedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
        WidgetSnapshotStore.save(snap)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
