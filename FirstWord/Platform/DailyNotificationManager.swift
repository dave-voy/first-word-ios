import Foundation
import UserNotifications

public struct NotificationPermissionStatus: Sendable, Equatable {
    public let authorizationStatus: UNAuthorizationStatus
    public let lockScreenEnabled: Bool
    public let alertsEnabled: Bool
    public let scheduledCount: Int

    public var isGranted: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional
    }
}

public enum DailyNotificationManager {
    private static let identifierPrefix = "com.firstword.app.daily."
    public static let categoryIdentifier = "FIRSTWORD_DAILY_SCRIPTURE"
    public static let openActionIdentifier = "FIRSTWORD_OPEN_READING"

    public static func registerCategories() {
        let readAction = UNNotificationAction(
            identifier: openActionIdentifier,
            title: "Read Today's Scripture",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: categoryIdentifier,
            actions: [readAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    public static func inspectStatus() async -> NotificationPermissionStatus {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let pending = await center.pendingNotificationRequests()
        let count = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }.count
        return NotificationPermissionStatus(
            authorizationStatus: settings.authorizationStatus,
            lockScreenEnabled: settings.lockScreenSetting == .enabled,
            alertsEnabled: settings.alertSetting == .enabled,
            scheduledCount: count
        )
    }

    public static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted {
            registerCategories()
        }
        return granted
    }

    public static func rescheduleUpcomingNotifications() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }

        let existing = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: existing)

        guard let reminder = try? await UserDatabase.shared.loadReminderPreferences(),
              reminder.isEnabled
        else { return }

        guard let dashboard = try? await UserDatabase.shared.loadJourneyDashboard(),
              !dashboard.assignments.isEmpty
        else { return }

        let prefs = (try? await UserDatabase.shared.loadUserPreferences()) ?? UserPreferencesState()
        let zoneId = reminder.timeZoneId.isEmpty ? TimeZone.current.identifier : reminder.timeZoneId
        let tz = TimeZone(identifier: zoneId) ?? TimeZone.current
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz

        let today = SimpleCalendarDate.today(timeZoneIdentifier: zoneId)
        let now = Date()

        // iOS allows max 64 pending local notifications per app; schedule rolling 56 days ahead.
        let upcoming = dashboard.assignments
            .filter { $0.scheduledDate >= today }
            .prefix(56)

        for day in upcoming {
            var comps = DateComponents()
            comps.calendar = cal
            comps.timeZone = tz
            comps.year = day.scheduledDate.year
            comps.month = day.scheduledDate.month
            comps.day = day.scheduledDate.day
            comps.hour = reminder.hour
            comps.minute = reminder.minute
            comps.second = 0

            if let fireDate = cal.date(from: comps), fireDate <= now {
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = String(format: "FIRST WORD • DAY %03d", day.dayNumber)
            content.subtitle = day.summaryTitle
            if reminder.showVersePreview, let first = day.passages.first {
                let verses = (try? await BibleDatabase.shared.passageChapters(
                    translationId: prefs.preferredTranslationId,
                    passage: first.asPassageRange
                ).first?.verses) ?? []
                if let lead = verses.first {
                    content.body = "“\(lead.text)” — \(first.displayTitle) (\(prefs.preferredTranslationId))"
                } else {
                    content.body = "\(day.encouragementNote) Read today's NT & OT portions."
                }
            } else {
                content.body = "Today's paired reading is ready: \(day.summaryTitle)."
            }
            content.sound = .default
            content.categoryIdentifier = categoryIdentifier
            content.threadIdentifier = "daily-scripture"
            content.interruptionLevel = .timeSensitive
            content.userInfo = [
                "dayNumber": day.dayNumber,
                "url": "\(FirstWordSharedConstants.urlScheme)://today"
            ]

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(
                identifier: "\(identifierPrefix)\(day.dayNumber)",
                content: content,
                trigger: trigger
            )
            try? await center.add(req)
        }
    }
}
