import Foundation

public enum AppGroupPaths {
    public static func containerDirectory() -> URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: FirstWordSharedConstants.appGroupID
        ) {
            return groupURL
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }

    public static func appSupportDirectory() -> URL {
        let base = containerDirectory().appendingPathComponent("FirstWordData", isDirectory: true)
        if !FileManager.default.fileExists(atPath: base.path) {
            try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        }
        return base
    }

    public static func userDatabaseURL() -> URL {
        appSupportDirectory().appendingPathComponent(FirstWordSharedConstants.userDatabaseFileName)
    }

    public static func extraTranslationsDatabaseURL() -> URL {
        appSupportDirectory().appendingPathComponent(FirstWordSharedConstants.downloadedTranslationsDatabaseFileName)
    }

    public static func widgetSnapshotURL() -> URL {
        appSupportDirectory().appendingPathComponent(FirstWordSharedConstants.widgetSnapshotFileName)
    }

    public static func latestWallpaperURL() -> URL {
        appSupportDirectory().appendingPathComponent("latest_lockscreen_wallpaper.png")
    }
}

public enum WidgetSnapshotStore {
    public static func save(_ snapshot: WidgetDailySnapshot) {
        let url = AppGroupPaths.widgetSnapshotURL()
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
    }

    public static func load() -> WidgetDailySnapshot {
        let url = AppGroupPaths.widgetSnapshotURL()
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(WidgetDailySnapshot.self, from: data) {
            return decoded
        }
        return fallbackSnapshot()
    }

    public static func fallbackSnapshot() -> WidgetDailySnapshot {
        let today = SimpleCalendarDate.today(timeZoneIdentifier: TimeZone.current.identifier)
        let entry = StudyGuidePlanCatalog.days.first
        let ntTitle = entry?.ntPassage.displayTitle ?? "Matt. 1"
        let otTitle = entry?.otPassage.displayTitle ?? "Gen. 1–2"
        return WidgetDailySnapshot(
            dayNumber: 1,
            totalDays: 365,
            monthDayLabel: today.formatted("MMM d"),
            summaryTitle: "\(ntTitle)  •  \(otTitle)",
            verseExcerpt: "Before the world gets your attention, let the Word of God have yours.",
            translationCode: "BSB",
            annualPercent: 0,
            streakDays: 0,
            passages: [
                WidgetPassageSnapshot(
                    sectionIndex: 0,
                    sectionBadge: "NT",
                    displayTitle: ntTitle,
                    bookNumber: entry?.ntPassage.bookNumber ?? 40,
                    startChapter: entry?.ntPassage.startChapter ?? 1,
                    startVerse: entry?.ntPassage.startVerse,
                    endChapter: entry?.ntPassage.endChapter ?? 1,
                    endVerse: entry?.ntPassage.endVerse,
                    isCompleted: false
                ),
                WidgetPassageSnapshot(
                    sectionIndex: 1,
                    sectionBadge: "OT",
                    displayTitle: otTitle,
                    bookNumber: entry?.otPassage.bookNumber ?? 1,
                    startChapter: entry?.otPassage.startChapter ?? 1,
                    startVerse: entry?.otPassage.startVerse,
                    endChapter: entry?.otPassage.endChapter ?? 2,
                    endVerse: entry?.otPassage.endVerse,
                    isCompleted: false
                )
            ],
            updatedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
    }
}
