import Foundation

public struct ScheduledDayPlan: Sendable, Hashable {
    public let dayNumber: Int
    public let monthNumber: Int
    public let dayOfMonth: Int
    public let scheduledDate: SimpleCalendarDate
    public let chapters: [ChapterRef]
    public let passages: [PassageRange]
    public let summaryTitle: String
    public let estimatedMinutes: Int
    public let encouragementNote: String
}

public struct ScheduleValidationResult: Sendable {
    public let isValid: Bool
    public let totalDays: Int
    public let totalChapters: Int
    public let duplicateChapters: [ChapterRef]
    public let missingChapters: [ChapterRef]
    public let minChaptersPerDay: Int
    public let maxChaptersPerDay: Int
    public let finishesWithRevelation: Bool
    public let errors: [String]
}

public struct CatchUpDistribution: Sendable {
    public let updatedDays: [ScheduledDayPlan]
    public let remainingChaptersCount: Int
    public let averageChaptersPerRemainingDay: Double
}

public enum ReadingPlanEngine {
    public static let totalAnnualDays = 365

    private static let encouragementByMilestone = [
        "Your journey through God's Word begins today.",
        "Steady faithfulness builds a deep root in Scripture.",
        "Before the noise of the day, receive His quiet wisdom.",
        "Let every passage anchor your thoughts in truth.",
        "One faithful day at a time — keep walking in the Word.",
        "Grace for today. Strength for tomorrow."
    ]

    public static func generatePlan(
        planType: ReadingPlanType,
        startDate: SimpleCalendarDate,
        alignDec31OnLeapYear: Bool = false,
        chapterWordCounts: [String: Int] = [:]
    ) -> [ScheduledDayPlan] {
        let scheduledDates = computeScheduledDates(
            startDate: startDate,
            totalDays: totalAnnualDays,
            alignDec31OnLeapYear: alignDec31OnLeapYear
        )

        if planType == .oneYearStudyGuide {
            return StudyGuidePlanCatalog.days.enumerated().map { index, entry in
                let date = scheduledDates[index]
                let passages = [entry.ntPassage, entry.otPassage]
                var seenKeys = Set<String>()
                var chapters: [ChapterRef] = []
                for ch in (entry.ntPassage.chaptersCovered() + entry.otPassage.chaptersCovered()) {
                    if seenKeys.insert(ch.id).inserted {
                        chapters.append(ch)
                    }
                }
                let estMinutes = estimatePassagesMinutes(passages, chapterWordCounts: chapterWordCounts)
                let note: String
                switch entry.dayNumber {
                case 1:
                    note = "Your paired New & Old Testament journey begins today."
                case 365:
                    note = "Today you complete Revelation 22 and Malachi 3–4."
                default:
                    note = encouragementByMilestone[entry.dayNumber % encouragementByMilestone.count]
                }
                return ScheduledDayPlan(
                    dayNumber: entry.dayNumber,
                    monthNumber: entry.monthNumber,
                    dayOfMonth: entry.dayOfMonth,
                    scheduledDate: date,
                    chapters: chapters,
                    passages: passages,
                    summaryTitle: "\(entry.ntPassage.displayTitle)  •  \(entry.otPassage.displayTitle)",
                    estimatedMinutes: estMinutes,
                    encouragementNote: note
                )
            }
        }

        let chaptersPerDay: [[ChapterRef]]
        switch planType {
        case .canonical365:
            chaptersPerDay = distributeEvenly(CanonicalBibleCatalog.allCanonicalChapters, totalDays: totalAnnualDays)
        case .otNtCombined365:
            chaptersPerDay = generateOtNtCombined(totalDays: totalAnnualDays)
        case .chronological365:
            chaptersPerDay = distributeEvenly(buildChronologicalChapterOrder(), totalDays: totalAnnualDays)
        case .oneYearStudyGuide:
            chaptersPerDay = []
        }

        return chaptersPerDay.enumerated().map { index, chapters in
            let dayNumber = index + 1
            let date = scheduledDates[index]
            let passages = buildPassagesFromChapters(chapters)
            let summaryTitle = CanonicalBibleCatalog.formatChapterGroup(chapters)
            let estMinutes = estimateReadingMinutes(chapters, chapterWordCounts: chapterWordCounts)
            let note: String
            switch dayNumber {
            case 1:
                note = "Your journey through God's Word begins today."
            case 365:
                note = "Today you complete the final chapters of Revelation."
            default:
                note = encouragementByMilestone[dayNumber % encouragementByMilestone.count]
            }
            return ScheduledDayPlan(
                dayNumber: dayNumber,
                monthNumber: date.month,
                dayOfMonth: date.day,
                scheduledDate: date,
                chapters: chapters,
                passages: passages,
                summaryTitle: summaryTitle,
                estimatedMinutes: estMinutes,
                encouragementNote: note
            )
        }
    }

    public static func buildPassagesFromChapters(_ chapters: [ChapterRef]) -> [PassageRange] {
        guard let first = chapters.first else { return [] }
        var result: [PassageRange] = []
        var currentBook = first.bookNumber
        var currentBookName = first.bookName
        var startCh = first.chapterNumber
        var prevCh = startCh

        func flush() {
            let section: ReadingSection = currentBook >= 40 ? .nt : .ot
            let title = startCh == prevCh ? "\(currentBookName) \(startCh)" : "\(currentBookName) \(startCh)–\(prevCh)"
            result.append(
                PassageRange(
                    section: section,
                    bookNumber: currentBook,
                    bookName: currentBookName,
                    startChapter: startCh,
                    startVerse: nil,
                    endChapter: prevCh,
                    endVerse: nil,
                    displayTitle: title
                )
            )
        }

        for ch in chapters.dropFirst() {
            if ch.bookNumber == currentBook && ch.chapterNumber == prevCh + 1 {
                prevCh = ch.chapterNumber
            } else {
                flush()
                currentBook = ch.bookNumber
                currentBookName = ch.bookName
                startCh = ch.chapterNumber
                prevCh = ch.chapterNumber
            }
        }
        flush()
        return result
    }

    public static func computeScheduledDates(
        startDate: SimpleCalendarDate,
        totalDays: Int = totalAnnualDays,
        alignDec31OnLeapYear: Bool = false
    ) -> [SimpleCalendarDate] {
        var dates: [SimpleCalendarDate] = []
        dates.reserveCapacity(totalDays)
        var cursor = startDate
        var skippedFeb29 = false
        while dates.count < totalDays {
            if alignDec31OnLeapYear && !skippedFeb29 && cursor.month == 2 && cursor.day == 29 {
                skippedFeb29 = true
                cursor = cursor.addingDays(1)
                continue
            }
            dates.append(cursor)
            cursor = cursor.addingDays(1)
        }
        return dates
    }

    public static func resolveCurrentScheduledDay(
        assignments: [ScheduledDayPlan],
        today: SimpleCalendarDate
    ) -> Int {
        guard let first = assignments.first, let last = assignments.last else { return 1 }
        if today < first.scheduledDate { return 1 }
        if let exact = assignments.first(where: { $0.scheduledDate == today }) {
            return exact.dayNumber
        }
        return assignments.last(where: { $0.scheduledDate <= today })?.dayNumber ?? last.dayNumber
    }

    public static func estimateReadingMinutes(
        _ chapters: [ChapterRef],
        chapterWordCounts: [String: Int] = [:]
    ) -> Int {
        guard !chapters.isEmpty else { return 0 }
        let totalWords = chapters.reduce(0) { sum, ref in
            sum + (chapterWordCounts[ref.id] ?? averageWordsForChapter(ref.bookNumber, ref.chapterNumber))
        }
        return max(2, Int(ceil(Double(totalWords) / 190.0)))
    }

    public static func estimatePassagesMinutes(
        _ passages: [PassageRange],
        chapterWordCounts: [String: Int] = [:]
    ) -> Int {
        guard !passages.isEmpty else { return 0 }
        let total = passages.reduce(0) { $0 + estimateSinglePassageMinutes($1, chapterWordCounts: chapterWordCounts) }
        return max(3, total)
    }

    public static func estimateSinglePassageMinutes(
        _ passage: PassageRange,
        chapterWordCounts: [String: Int] = [:]
    ) -> Int {
        let chCount = max(1, passage.endChapter - passage.startChapter + 1)
        let rawWords = (passage.startChapter...passage.endChapter).reduce(0) { sum, ch in
            let key = "\(passage.bookNumber):\(ch)"
            return sum + (chapterWordCounts[key] ?? averageWordsForChapter(passage.bookNumber, ch))
        }
        let adjustedWords: Int
        if passage.startVerse != nil || passage.endVerse != nil {
            adjustedWords = chCount == 1 ? Int(Double(rawWords) * 0.55) : Int(Double(rawWords) * 0.75)
        } else {
            adjustedWords = rawWords
        }
        return max(2, Int(ceil(Double(adjustedWords) / 190.0)))
    }

    private static func averageWordsForChapter(_ bookNumber: Int, _ chapterNumber: Int) -> Int {
        if bookNumber == 19 && chapterNumber == 119 { return 2400 }
        if bookNumber == 19 { return 320 }
        if bookNumber == 1 && (1...3).contains(chapterNumber) { return 760 }
        return 660
    }

    public static func distributeEvenly(
        _ orderedChapters: [ChapterRef],
        totalDays: Int
    ) -> [[ChapterRef]] {
        let total = orderedChapters.count
        var result: [[ChapterRef]] = []
        result.reserveCapacity(totalDays)
        for day in 1...totalDays {
            let startIdx = ((day - 1) * total) / totalDays
            let endIdx = (day * total) / totalDays
            result.append(Array(orderedChapters[startIdx..<endIdx]))
        }
        return result
    }

    private static func generateOtNtCombined(totalDays: Int) -> [[ChapterRef]] {
        let ot = CanonicalBibleCatalog.allCanonicalChapters.filter { $0.bookNumber <= 39 }
        let nt = CanonicalBibleCatalog.allCanonicalChapters.filter { $0.bookNumber >= 40 }
        let otBuckets = distributeEvenly(ot, totalDays: totalDays)
        let ntBuckets = distributeEvenly(nt, totalDays: totalDays)
        return (0..<totalDays).map { otBuckets[$0] + ntBuckets[$0] }
    }

    public static func computeCatchUpRedistribution(
        currentSchedule: [ScheduledDayPlan],
        completedChapterKeys: Set<String>,
        fromDay: Int,
        chapterWordCounts: [String: Int] = [:]
    ) -> CatchUpDistribution {
        let clampedFrom = min(max(1, fromDay), totalAnnualDays)
        let remainingAssignments = currentSchedule.filter { $0.dayNumber >= clampedFrom }
        let earlierIncomplete = currentSchedule
            .filter { $0.dayNumber < clampedFrom }
            .flatMap { $0.chapters }
            .filter { !completedChapterKeys.contains($0.id) }
        let futureIncomplete = remainingAssignments
            .flatMap { $0.chapters }
            .filter { !completedChapterKeys.contains($0.id) }

        var seen = Set<String>()
        var allRemaining: [ChapterRef] = []
        for ch in (earlierIncomplete + futureIncomplete) {
            if seen.insert(ch.id).inserted {
                allRemaining.append(ch)
            }
        }

        let remainingDaysCount = max(1, remainingAssignments.count)
        let buckets = distributeEvenly(allRemaining, totalDays: remainingDaysCount)
        let updated = remainingAssignments.enumerated().map { idx, oldDay in
            let newChapters = buckets[idx]
            let newPassages = buildPassagesFromChapters(newChapters)
            return ScheduledDayPlan(
                dayNumber: oldDay.dayNumber,
                monthNumber: oldDay.monthNumber,
                dayOfMonth: oldDay.dayOfMonth,
                scheduledDate: oldDay.scheduledDate,
                chapters: newChapters,
                passages: newPassages,
                summaryTitle: newChapters.isEmpty
                    ? "Caught Up — Reflection Day"
                    : CanonicalBibleCatalog.formatChapterGroup(newChapters),
                estimatedMinutes: estimateReadingMinutes(newChapters, chapterWordCounts: chapterWordCounts),
                encouragementNote: "Your journey is still yours. One passage at a time."
            )
        }
        let avg = Double(allRemaining.count) / Double(remainingDaysCount)
        return CatchUpDistribution(
            updatedDays: updated,
            remainingChaptersCount: allRemaining.count,
            averageChaptersPerRemainingDay: avg
        )
    }

    public static func buildChronologicalChapterOrder() -> [ChapterRef] {
        let byBook = Dictionary(grouping: CanonicalBibleCatalog.allCanonicalChapters, by: { $0.bookNumber })
        func ch(_ book: Int, _ range: ClosedRange<Int>) -> [ChapterRef] {
            let list = byBook[book] ?? []
            return range.compactMap { n in list.indices.contains(n - 1) ? list[n - 1] : nil }
        }
        func all(_ book: Int) -> [ChapterRef] { byBook[book] ?? [] }

        var ordered: [ChapterRef] = []
        ordered += ch(1, 1...11)
        ordered += all(18)
        ordered += ch(1, 12...50)
        ordered += all(2) + all(3) + all(4) + all(5)
        ordered += all(6) + all(7) + all(8)
        ordered += all(9) + all(10) + all(13)
        ordered += ch(19, 1...72)
        ordered += ch(11, 1...11)
        ordered += all(20) + all(21) + all(22)
        ordered += ch(19, 73...150)
        ordered += ch(11, 12...22)
        ordered += ch(12, 1...17)
        ordered += ch(14, 1...28)
        ordered += all(31) + all(29) + all(32) + all(30)
        ordered += all(28) + all(33) + all(23) + all(34)
        ordered += ch(12, 18...25) + ch(14, 29...36)
        ordered += all(36) + all(35) + all(24) + all(25)
        ordered += all(26) + all(27)
        ordered += ch(15, 1...6) + all(37) + all(38) + all(17)
        ordered += ch(15, 7...10) + all(16) + all(39)
        ordered += all(42) + all(40) + all(41) + all(43)
        ordered += ch(44, 1...14)
        ordered += all(59) + all(48)
        ordered += ch(44, 15...18)
        ordered += all(52) + all(53)
        ordered += ch(44, 19...20)
        ordered += all(46) + all(47) + all(45)
        ordered += ch(44, 21...28)
        ordered += all(49) + all(51) + all(57) + all(50)
        ordered += all(54) + all(56) + all(60) + all(55)
        ordered += all(61) + all(58) + all(65)
        ordered += all(62) + all(63) + all(64) + all(66)
        return ordered
    }

    public static func validateSchedule(
        planType: ReadingPlanType,
        schedule: [ScheduledDayPlan]
    ) -> ScheduleValidationResult {
        var errors: [String] = []
        if schedule.count != totalAnnualDays {
            errors.append("Expected \(totalAnnualDays) days, found \(schedule.count)")
        }
        if schedule.map({ $0.dayNumber }) != Array(1...totalAnnualDays) {
            errors.append("Day numbers are not strictly 1..365")
        }

        let allAssigned = schedule.flatMap { $0.chapters }
        var seen = Set<String>()
        var duplicates: [ChapterRef] = []
        for ch in allAssigned {
            if !seen.insert(ch.id).inserted {
                duplicates.append(ch)
            }
        }
        let missing = CanonicalBibleCatalog.allCanonicalChapters.filter { !seen.contains($0.id) }
        if !missing.isEmpty {
            errors.append("Missing \(missing.count) canonical chapters")
        }
        if planType != .oneYearStudyGuide && !duplicates.isEmpty {
            errors.append("Found \(duplicates.count) duplicate chapter assignments")
        }
        if planType == .oneYearStudyGuide {
            let validPairs = schedule.allSatisfy { day in
                day.passages.count == 2 &&
                    day.passages[0].section == .nt &&
                    day.passages[1].section == .ot
            }
            if !validPairs {
                errors.append("Study guide days must each have paired NT and OT passages")
            }
        }
        let counts = schedule.map { $0.chapters.count }
        let minCount = counts.min() ?? 0
        let maxCount = counts.max() ?? 0
        let finishesRev = schedule.last?.chapters.contains(where: { $0.bookNumber == 66 && $0.chapterNumber == 22 }) ?? false
        if !finishesRev {
            errors.append("Final reading day does not complete Revelation 22")
        }
        if planType == .canonical365 {
            if let first = schedule.first?.chapters.first, first.bookNumber != 1 || first.chapterNumber != 1 {
                errors.append("Canonical plan does not start at Genesis 1")
            }
            if minCount < 3 || maxCount > 4 {
                errors.append("Canonical plan chapters/day out of 3..4 bounds")
            }
        }
        return ScheduleValidationResult(
            isValid: errors.isEmpty,
            totalDays: schedule.count,
            totalChapters: seen.count,
            duplicateChapters: planType == .oneYearStudyGuide ? [] : duplicates,
            missingChapters: missing,
            minChaptersPerDay: minCount,
            maxChaptersPerDay: maxCount,
            finishesWithRevelation: finishesRev,
            errors: errors
        )
    }

    public static func computeDayStatus(fromPassageStatuses statuses: [ReadingStatus]) -> ReadingStatus {
        guard !statuses.isEmpty else { return .notStarted }
        if statuses.allSatisfy({ $0 == .completed }) { return .completed }
        if statuses.contains(where: { $0 == .completed || $0 == .inProgress }) { return .inProgress }
        return .notStarted
    }
}
