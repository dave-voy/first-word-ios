import Foundation
import XCTest
@testable import FirstWord

final class FirstWordDomainTests: XCTestCase {
    func testCanonicalStructureTotals() {
        XCTAssertEqual(CanonicalBibleCatalog.books.count, 66)
        XCTAssertEqual(CanonicalBibleCatalog.books.filter { $0.testament == .old }.count, 39)
        XCTAssertEqual(CanonicalBibleCatalog.books.filter { $0.testament == .new }.count, 27)
        XCTAssertEqual(CanonicalBibleCatalog.allCanonicalChapters.count, 1189)
    }

    func testPairedOneYearStudyGuideValidationAndCoverage() throws {
        XCTAssertEqual(StudyGuidePlanCatalog.days.count, 365)
        let start = SimpleCalendarDate(year: 2026, month: 1, day: 1)
        let schedule = ReadingPlanEngine.generatePlan(planType: .oneYearStudyGuide, startDate: start)
        let validation = ReadingPlanEngine.validateSchedule(planType: .oneYearStudyGuide, schedule: schedule)
        XCTAssertTrue(validation.isValid, validation.errors.joined(separator: "; "))
        XCTAssertEqual(validation.totalDays, 365)
        XCTAssertEqual(validation.totalChapters, 1189)
        XCTAssertTrue(validation.finishesWithRevelation)

        let day1 = try XCTUnwrap(schedule.first)
        XCTAssertEqual(day1.passages.count, 2)
        XCTAssertEqual(day1.passages[0].displayTitle, "Matt. 1")
        XCTAssertEqual(day1.passages[1].displayTitle, "Gen. 1–2")

        let day365 = try XCTUnwrap(schedule.last)
        XCTAssertEqual(day365.passages[0].displayTitle, "Rev. 22")
        XCTAssertEqual(day365.passages[1].displayTitle, "Mal. 3–4")
    }

    func testAlternatePlansValidateAndHandleLeapYear() {
        let leapStart = SimpleCalendarDate(year: 2024, month: 1, day: 1)
        for planType in [ReadingPlanType.canonical365, .otNtCombined365, .chronological365] {
            let schedule = ReadingPlanEngine.generatePlan(
                planType: planType,
                startDate: leapStart,
                alignDec31OnLeapYear: true
            )
            let result = ReadingPlanEngine.validateSchedule(planType: planType, schedule: schedule)
            XCTAssertTrue(result.isValid, "\(planType): \(result.errors)")
            XCTAssertEqual(schedule.last?.scheduledDate, SimpleCalendarDate(year: 2024, month: 12, day: 31))
        }
    }

    func testBibleReferenceParserMatchesAndFallbacks() {
        let john316 = BibleReferenceParser.parse("John 3:16")
        XCTAssertEqual(john316?.bookNumber, 43)
        XCTAssertEqual(john316?.chapterNumber, 3)
        XCTAssertEqual(john316?.verseNumber, 16)

        let ps23 = BibleReferenceParser.parse("Ps 23")
        XCTAssertEqual(ps23?.bookNumber, 19)
        XCTAssertEqual(ps23?.chapterNumber, 23)
        XCTAssertNil(ps23?.verseNumber)

        XCTAssertNil(BibleReferenceParser.parse("living water"))
    }

    func testBundledBibleSQLiteVerseCountsFTSAndExactSlices() async throws {
        let db = BibleDatabase.shared
        let translations = try await db.listInstalledTranslations()
        XCTAssertTrue(translations.contains(where: { $0.id == "BSB" && $0.verseCount == 31102 }))
        XCTAssertTrue(translations.contains(where: { $0.id == "KJV" && $0.verseCount == 31102 }))

        let matt5a = PassageRange(
            section: .nt,
            bookNumber: 40,
            bookName: "Matthew",
            startChapter: 5,
            startVerse: 1,
            endChapter: 5,
            endVerse: 20,
            displayTitle: "Matt. 5:1–20"
        )
        let slice = try await db.passageChapters(translationId: "BSB", passage: matt5a)
        XCTAssertEqual(slice.count, 1)
        XCTAssertEqual(slice.first?.verses.first?.verseNumber, 1)
        XCTAssertEqual(slice.first?.verses.last?.verseNumber, 20)

        let hits = try await db.searchVerses(translationId: "KJV", query: "shepherd")
        XCTAssertTrue(hits.contains(where: { $0.bookNumber == 19 && $0.chapterNumber == 23 && $0.verseNumber == 1 }))
    }

    func testIndependentPassageCompletionAndBackupRoundTrip() async throws {
        let userDB = UserDatabase.shared
        try await userDB.createNewPlan(
            planType: .oneYearStudyGuide,
            startDate: SimpleCalendarDate(year: 2026, month: 1, day: 1)
        )
        try await userDB.setPassageCompleted(dayNumber: 5, sectionIndex: 0, completed: true)

        let dash = try await userDB.loadJourneyDashboard()
        let day5 = try XCTUnwrap(dash.assignments.first(where: { $0.dayNumber == 5 }))
        let day6 = try XCTUnwrap(dash.assignments.first(where: { $0.dayNumber == 6 }))
        XCTAssertEqual(day5.passages[0].status, .completed)
        XCTAssertEqual(day6.passages[0].status, .notStarted)

        let exported = try await BackupManager.exportBackupData()
        try await userDB.setPassageCompleted(dayNumber: 5, sectionIndex: 0, completed: false)
        try await BackupManager.restoreBackupData(exported)

        let restoredDash = try await userDB.loadJourneyDashboard()
        let restoredDay5 = try XCTUnwrap(restoredDash.assignments.first(where: { $0.dayNumber == 5 }))
        XCTAssertEqual(restoredDay5.passages[0].status, .completed)
    }
}
