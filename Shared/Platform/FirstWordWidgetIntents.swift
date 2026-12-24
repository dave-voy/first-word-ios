import AppIntents
import Foundation
import WidgetKit

@available(iOS 17.0, *)
public struct ToggleTodayPassageIntent: AppIntent {
    public static var title: LocalizedStringResource = "Toggle Today's Scripture Portion"
    public static var description = IntentDescription(
        "Checks off or unchecks a New Testament or Old Testament portion directly from your iPhone widget."
    )

    @Parameter(title: "Day Number")
    public var dayNumber: Int

    @Parameter(title: "Section Index")
    public var sectionIndex: Int

    public init() {
        self.dayNumber = 1
        self.sectionIndex = 0
    }

    public init(dayNumber: Int, sectionIndex: Int) {
        self.dayNumber = dayNumber
        self.sectionIndex = sectionIndex
    }

    public func perform() async throws -> some IntentResult {
        _ = try await UserDatabase.shared.togglePassageCompleted(
            dayNumber: dayNumber,
            sectionIndex: sectionIndex
        )
        let dashboard = try await UserDatabase.shared.loadJourneyDashboard()
        let prefs = try await UserDatabase.shared.loadUserPreferences()
        if let activeDay = dashboard.activeReadingDay {
            let previous = WidgetSnapshotStore.load()
            var excerpt = previous.dayNumber == activeDay.dayNumber
                ? previous.verseExcerpt
                : "Your Word for today is waiting."
            if let firstPassage = activeDay.passages.first,
               let verses = try? await BibleDatabase.shared.passageChapters(
                   translationId: prefs.preferredTranslationId,
                   passage: firstPassage.asPassageRange
               ).first?.verses,
               let firstVerse = verses.first {
                excerpt = firstVerse.text
            }
            let snapshot = WidgetDailySnapshot(
                dayNumber: activeDay.dayNumber,
                totalDays: ReadingPlanEngine.totalAnnualDays,
                monthDayLabel: activeDay.scheduledDate.formatted("MMM d"),
                summaryTitle: activeDay.summaryTitle,
                verseExcerpt: excerpt,
                translationCode: prefs.preferredTranslationId,
                annualPercent: dashboard.annualCompletionPercent,
                streakDays: dashboard.currentStreakDays,
                passages: activeDay.passages.map {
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
            WidgetSnapshotStore.save(snapshot)
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
