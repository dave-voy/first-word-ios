import Foundation

public enum Testament: String, Codable, Sendable, CaseIterable {
    case old = "OLD"
    case new = "NEW"

    public var title: String {
        switch self {
        case .old: return "Old Testament"
        case .new: return "New Testament"
        }
    }
}

public enum ReadingStatus: String, Codable, Sendable, CaseIterable {
    case notStarted = "NOT_STARTED"
    case inProgress = "IN_PROGRESS"
    case completed = "COMPLETED"

    public var label: String {
        switch self {
        case .notStarted: return "Not Started"
        case .inProgress: return "In Progress"
        case .completed: return "Completed"
        }
    }
}

public enum ReadingSection: String, Codable, Sendable, CaseIterable {
    case nt = "NT"
    case ot = "OT"
    case read = "READ"

    public var badge: String { rawValue }

    public var fullLabel: String {
        switch self {
        case .nt: return "New Testament"
        case .ot: return "Old Testament"
        case .read: return "Scripture"
        }
    }
}

public enum ReadingPlanType: String, Codable, Sendable, CaseIterable, Identifiable {
    case oneYearStudyGuide = "ONE_YEAR_STUDY_GUIDE"
    case canonical365 = "CANONICAL_365"
    case otNtCombined365 = "OT_NT_COMBINED_365"
    case chronological365 = "CHRONOLOGICAL_365"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .oneYearStudyGuide:
            return "One Year Study Guide (NT + OT)"
        case .canonical365:
            return "Canonical 365"
        case .otNtCombined365:
            return "Old & New Testament Chapters"
        case .chronological365:
            return "Chronological 365"
        }
    }

    public var descriptionText: String {
        switch self {
        case .oneYearStudyGuide:
            return "Daily paired New Testament & Old Testament readings across Jan–Dec (365 days, two checkoffs per day)."
        case .canonical365:
            return "Read straight through from Genesis to Revelation in 365 days (3–4 chapters/day)."
        case .otNtCombined365:
            return "Pair complete Old Testament chapters with complete New Testament chapters daily."
        case .chronological365:
            return "Follow biblical history in the sequence events unfolded, completing all 1,189 chapters."
        }
    }
}

public enum CatchUpMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case standard = "STANDARD"
    case catchUp = "CATCH_UP"
    case flexible = "FLEXIBLE"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: return "Standard"
        case .catchUp: return "Catch-Up"
        case .flexible: return "Flexible"
        }
    }

    public var summaryText: String {
        switch self {
        case .standard:
            return "Keep your original daily schedule while retaining earlier missed readings so you can catch up whenever ready."
        case .catchUp:
            return "Gently redistribute remaining unfinished readings across the days left in your 365-day plan."
        case .flexible:
            return "Advance at your own pace from your next unread assignment while tracking your annual completion."
        }
    }
}

public enum AppThemeMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case system = "SYSTEM"
    case light = "LIGHT"
    case dark = "DARK"
    case highContrastLight = "HIGH_CONTRAST_LIGHT"
    case highContrastDark = "HIGH_CONTRAST_DARK"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Warm Ivory"
        case .dark: return "Midnight Study"
        case .highContrastLight: return "High Contrast Light"
        case .highContrastDark: return "High Contrast Dark"
        }
    }
}

public enum WallpaperTemplate: String, Codable, Sendable, CaseIterable, Identifiable {
    case minimalist = "MINIMALIST"
    case classicBible = "CLASSIC_BIBLE"
    case nature = "NATURE"
    case sunrise = "SUNRISE"
    case darkMode = "DARK_MODE"
    case elegantTypography = "ELEGANT_TYPOGRAPHY"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .minimalist: return "Minimalist"
        case .classicBible: return "Classic Bible"
        case .nature: return "Nature"
        case .sunrise: return "Sunrise"
        case .darkMode: return "Dark Mode"
        case .elegantTypography: return "Editorial"
        }
    }

    public var subtitle: String {
        switch self {
        case .minimalist: return "Warm ivory paper with quiet serif focus"
        case .classicBible: return "Deep forest green & muted gold rule"
        case .nature: return "Layered pine ridges in calm twilight"
        case .sunrise: return "Soft morning dawn horizon & golden glow"
        case .darkMode: return "Midnight charcoal optimized for OLED screens"
        case .elegantTypography: return "Centered classic drop-cap typography"
        }
    }
}

public enum WallpaperTextAlign: String, Codable, Sendable, CaseIterable, Identifiable {
    case left = "LEFT"
    case center = "CENTER"

    public var id: String { rawValue }
    public var label: String { self == .center ? "Centered" : "Left Aligned" }
}

public enum WallpaperExcerptLength: String, Codable, Sendable, CaseIterable, Identifiable {
    case short = "SHORT"
    case medium = "MEDIUM"
    case long = "LONG"

    public var id: String { rawValue }

    public var maxVerses: Int {
        switch self {
        case .short: return 1
        case .medium: return 2
        case .long: return 4
        }
    }

    public var label: String {
        switch self {
        case .short: return "Short (1 verse)"
        case .medium: return "Medium (2 verses)"
        case .long: return "Long (3–4 verses)"
        }
    }
}

public enum WallpaperFontStyle: String, Codable, Sendable, CaseIterable, Identifiable {
    case serif = "SERIF"
    case editorial = "EDITORIAL"
    case sans = "SANS"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .serif: return "Lora Serif"
        case .editorial: return "Editorial Bold Serif"
        case .sans: return "Plus Jakarta Sans"
        }
    }
}

public struct CanonicalBookSpec: Codable, Sendable, Hashable, Identifiable {
    public let bookNumber: Int
    public let name: String
    public let shortName: String
    public let testament: Testament
    public let category: String
    public let chapterCount: Int

    public var id: Int { bookNumber }
}

public struct ChapterRef: Codable, Sendable, Hashable, Identifiable {
    public let bookNumber: Int
    public let bookName: String
    public let chapterNumber: Int

    public var id: String { "\(bookNumber):\(chapterNumber)" }
    public var label: String { "\(bookName) \(chapterNumber)" }
}

public struct PassageRange: Codable, Sendable, Hashable {
    public let section: ReadingSection
    public let bookNumber: Int
    public let bookName: String
    public let startChapter: Int
    public let startVerse: Int?
    public let endChapter: Int
    public let endVerse: Int?
    public let displayTitle: String

    public func chaptersCovered() -> [ChapterRef] {
        (startChapter...endChapter).map {
            ChapterRef(bookNumber: bookNumber, bookName: bookName, chapterNumber: $0)
        }
    }
}

public struct SimpleCalendarDate: Codable, Sendable, Hashable, Comparable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public static func < (lhs: SimpleCalendarDate, rhs: SimpleCalendarDate) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

    public var epochDay: Int64 {
        var comps = DateComponents()
        comps.calendar = Self.utcGregorianCalendar
        comps.timeZone = TimeZone(secondsFromGMT: 0)
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 0
        comps.minute = 0
        comps.second = 0
        let date = comps.date ?? Date(timeIntervalSince1970: 0)
        return Int64(floor(date.timeIntervalSince1970 / 86_400.0))
    }

    public static func from(epochDay: Int64) -> SimpleCalendarDate {
        let date = Date(timeIntervalSince1970: TimeInterval(epochDay) * 86_400.0)
        let comps = utcGregorianCalendar.dateComponents([.year, .month, .day], from: date)
        return SimpleCalendarDate(
            year: comps.year ?? 2026,
            month: comps.month ?? 1,
            day: comps.day ?? 1
        )
    }

    public static func today(timeZoneIdentifier: String) -> SimpleCalendarDate {
        let tz = TimeZone(identifier: timeZoneIdentifier) ?? TimeZone.current
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let comps = cal.dateComponents([.year, .month, .day], from: Date())
        return SimpleCalendarDate(
            year: comps.year ?? 2026,
            month: comps.month ?? 1,
            day: comps.day ?? 1
        )
    }

    public func addingDays(_ days: Int) -> SimpleCalendarDate {
        Self.from(epochDay: epochDay + Int64(days))
    }

    public func toDate(in timeZoneIdentifier: String = TimeZone.current.identifier) -> Date {
        var comps = DateComponents()
        comps.calendar = Calendar(identifier: .gregorian)
        comps.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? TimeZone.current
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 12
        return comps.date ?? Date()
    }

    public func formatted(_ style: String, timeZoneIdentifier: String = TimeZone.current.identifier) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? TimeZone.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = style
        return formatter.string(from: toDate(in: timeZoneIdentifier))
    }

    private static let utcGregorianCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()
}

public enum FirstWordSharedConstants {
    public static let appGroupID = "group.com.firstword.app"
    public static let widgetSnapshotFileName = "widget_snapshot.json"
    public static let userDatabaseFileName = "FirstWordUser.sqlite"
    public static let downloadedTranslationsDatabaseFileName = "FirstWordExtraTranslations.sqlite"
    public static let urlScheme = "firstword"
}

public struct WidgetPassageSnapshot: Codable, Sendable, Equatable {
    public let sectionIndex: Int
    public let sectionBadge: String
    public let displayTitle: String
    public let bookNumber: Int
    public let startChapter: Int
    public let startVerse: Int?
    public let endChapter: Int
    public let endVerse: Int?
    public let isCompleted: Bool
}

public struct WidgetDailySnapshot: Codable, Sendable, Equatable {
    public let dayNumber: Int
    public let totalDays: Int
    public let monthDayLabel: String
    public let summaryTitle: String
    public let verseExcerpt: String
    public let translationCode: String
    public let annualPercent: Double
    public let streakDays: Int
    public let passages: [WidgetPassageSnapshot]
    public let updatedAtEpochMs: Int64
}
