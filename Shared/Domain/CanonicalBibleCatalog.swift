import Foundation

public enum CanonicalBibleCatalog {
    public static let totalBooks = 66
    public static let otBooks = 39
    public static let ntBooks = 27
    public static let otChapters = 929
    public static let ntChapters = 260
    public static let totalChapters = 1189

    public static let books: [CanonicalBookSpec] = [
        // Old Testament (39 books, 929 chapters)
        CanonicalBookSpec(bookNumber: 1, name: "Genesis", shortName: "Gen", testament: .old, category: "Pentateuch", chapterCount: 50),
        CanonicalBookSpec(bookNumber: 2, name: "Exodus", shortName: "Exod", testament: .old, category: "Pentateuch", chapterCount: 40),
        CanonicalBookSpec(bookNumber: 3, name: "Leviticus", shortName: "Lev", testament: .old, category: "Pentateuch", chapterCount: 27),
        CanonicalBookSpec(bookNumber: 4, name: "Numbers", shortName: "Num", testament: .old, category: "Pentateuch", chapterCount: 36),
        CanonicalBookSpec(bookNumber: 5, name: "Deuteronomy", shortName: "Deut", testament: .old, category: "Pentateuch", chapterCount: 34),
        CanonicalBookSpec(bookNumber: 6, name: "Joshua", shortName: "Josh", testament: .old, category: "History", chapterCount: 24),
        CanonicalBookSpec(bookNumber: 7, name: "Judges", shortName: "Judg", testament: .old, category: "History", chapterCount: 21),
        CanonicalBookSpec(bookNumber: 8, name: "Ruth", shortName: "Ruth", testament: .old, category: "History", chapterCount: 4),
        CanonicalBookSpec(bookNumber: 9, name: "1 Samuel", shortName: "1Sam", testament: .old, category: "History", chapterCount: 31),
        CanonicalBookSpec(bookNumber: 10, name: "2 Samuel", shortName: "2Sam", testament: .old, category: "History", chapterCount: 24),
        CanonicalBookSpec(bookNumber: 11, name: "1 Kings", shortName: "1Kgs", testament: .old, category: "History", chapterCount: 22),
        CanonicalBookSpec(bookNumber: 12, name: "2 Kings", shortName: "2Kgs", testament: .old, category: "History", chapterCount: 25),
        CanonicalBookSpec(bookNumber: 13, name: "1 Chronicles", shortName: "1Chr", testament: .old, category: "History", chapterCount: 29),
        CanonicalBookSpec(bookNumber: 14, name: "2 Chronicles", shortName: "2Chr", testament: .old, category: "History", chapterCount: 36),
        CanonicalBookSpec(bookNumber: 15, name: "Ezra", shortName: "Ezra", testament: .old, category: "History", chapterCount: 10),
        CanonicalBookSpec(bookNumber: 16, name: "Nehemiah", shortName: "Neh", testament: .old, category: "History", chapterCount: 13),
        CanonicalBookSpec(bookNumber: 17, name: "Esther", shortName: "Esth", testament: .old, category: "History", chapterCount: 10),
        CanonicalBookSpec(bookNumber: 18, name: "Job", shortName: "Job", testament: .old, category: "Poetry & Wisdom", chapterCount: 42),
        CanonicalBookSpec(bookNumber: 19, name: "Psalms", shortName: "Ps", testament: .old, category: "Poetry & Wisdom", chapterCount: 150),
        CanonicalBookSpec(bookNumber: 20, name: "Proverbs", shortName: "Prov", testament: .old, category: "Poetry & Wisdom", chapterCount: 31),
        CanonicalBookSpec(bookNumber: 21, name: "Ecclesiastes", shortName: "Eccl", testament: .old, category: "Poetry & Wisdom", chapterCount: 12),
        CanonicalBookSpec(bookNumber: 22, name: "Song of Solomon", shortName: "Song", testament: .old, category: "Poetry & Wisdom", chapterCount: 8),
        CanonicalBookSpec(bookNumber: 23, name: "Isaiah", shortName: "Isa", testament: .old, category: "Major Prophets", chapterCount: 66),
        CanonicalBookSpec(bookNumber: 24, name: "Jeremiah", shortName: "Jer", testament: .old, category: "Major Prophets", chapterCount: 52),
        CanonicalBookSpec(bookNumber: 25, name: "Lamentations", shortName: "Lam", testament: .old, category: "Major Prophets", chapterCount: 5),
        CanonicalBookSpec(bookNumber: 26, name: "Ezekiel", shortName: "Ezek", testament: .old, category: "Major Prophets", chapterCount: 48),
        CanonicalBookSpec(bookNumber: 27, name: "Daniel", shortName: "Dan", testament: .old, category: "Major Prophets", chapterCount: 12),
        CanonicalBookSpec(bookNumber: 28, name: "Hosea", shortName: "Hos", testament: .old, category: "Minor Prophets", chapterCount: 14),
        CanonicalBookSpec(bookNumber: 29, name: "Joel", shortName: "Joel", testament: .old, category: "Minor Prophets", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 30, name: "Amos", shortName: "Amos", testament: .old, category: "Minor Prophets", chapterCount: 9),
        CanonicalBookSpec(bookNumber: 31, name: "Obadiah", shortName: "Obad", testament: .old, category: "Minor Prophets", chapterCount: 1),
        CanonicalBookSpec(bookNumber: 32, name: "Jonah", shortName: "Jonah", testament: .old, category: "Minor Prophets", chapterCount: 4),
        CanonicalBookSpec(bookNumber: 33, name: "Micah", shortName: "Mic", testament: .old, category: "Minor Prophets", chapterCount: 7),
        CanonicalBookSpec(bookNumber: 34, name: "Nahum", shortName: "Nah", testament: .old, category: "Minor Prophets", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 35, name: "Habakkuk", shortName: "Hab", testament: .old, category: "Minor Prophets", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 36, name: "Zephaniah", shortName: "Zeph", testament: .old, category: "Minor Prophets", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 37, name: "Haggai", shortName: "Hag", testament: .old, category: "Minor Prophets", chapterCount: 2),
        CanonicalBookSpec(bookNumber: 38, name: "Zechariah", shortName: "Zech", testament: .old, category: "Minor Prophets", chapterCount: 14),
        CanonicalBookSpec(bookNumber: 39, name: "Malachi", shortName: "Mal", testament: .old, category: "Minor Prophets", chapterCount: 4),

        // New Testament (27 books, 260 chapters)
        CanonicalBookSpec(bookNumber: 40, name: "Matthew", shortName: "Matt", testament: .new, category: "Gospels", chapterCount: 28),
        CanonicalBookSpec(bookNumber: 41, name: "Mark", shortName: "Mark", testament: .new, category: "Gospels", chapterCount: 16),
        CanonicalBookSpec(bookNumber: 42, name: "Luke", shortName: "Luke", testament: .new, category: "Gospels", chapterCount: 24),
        CanonicalBookSpec(bookNumber: 43, name: "John", shortName: "John", testament: .new, category: "Gospels", chapterCount: 21),
        CanonicalBookSpec(bookNumber: 44, name: "Acts", shortName: "Acts", testament: .new, category: "Church History", chapterCount: 28),
        CanonicalBookSpec(bookNumber: 45, name: "Romans", shortName: "Rom", testament: .new, category: "Pauline Epistles", chapterCount: 16),
        CanonicalBookSpec(bookNumber: 46, name: "1 Corinthians", shortName: "1Cor", testament: .new, category: "Pauline Epistles", chapterCount: 16),
        CanonicalBookSpec(bookNumber: 47, name: "2 Corinthians", shortName: "2Cor", testament: .new, category: "Pauline Epistles", chapterCount: 13),
        CanonicalBookSpec(bookNumber: 48, name: "Galatians", shortName: "Gal", testament: .new, category: "Pauline Epistles", chapterCount: 6),
        CanonicalBookSpec(bookNumber: 49, name: "Ephesians", shortName: "Eph", testament: .new, category: "Pauline Epistles", chapterCount: 6),
        CanonicalBookSpec(bookNumber: 50, name: "Philippians", shortName: "Phil", testament: .new, category: "Pauline Epistles", chapterCount: 4),
        CanonicalBookSpec(bookNumber: 51, name: "Colossians", shortName: "Col", testament: .new, category: "Pauline Epistles", chapterCount: 4),
        CanonicalBookSpec(bookNumber: 52, name: "1 Thessalonians", shortName: "1Thess", testament: .new, category: "Pauline Epistles", chapterCount: 5),
        CanonicalBookSpec(bookNumber: 53, name: "2 Thessalonians", shortName: "2Thess", testament: .new, category: "Pauline Epistles", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 54, name: "1 Timothy", shortName: "1Tim", testament: .new, category: "Pauline Epistles", chapterCount: 6),
        CanonicalBookSpec(bookNumber: 55, name: "2 Timothy", shortName: "2Tim", testament: .new, category: "Pauline Epistles", chapterCount: 4),
        CanonicalBookSpec(bookNumber: 56, name: "Titus", shortName: "Titus", testament: .new, category: "Pauline Epistles", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 57, name: "Philemon", shortName: "Phlm", testament: .new, category: "Pauline Epistles", chapterCount: 1),
        CanonicalBookSpec(bookNumber: 58, name: "Hebrews", shortName: "Heb", testament: .new, category: "General Epistles", chapterCount: 13),
        CanonicalBookSpec(bookNumber: 59, name: "James", shortName: "Jas", testament: .new, category: "General Epistles", chapterCount: 5),
        CanonicalBookSpec(bookNumber: 60, name: "1 Peter", shortName: "1Pet", testament: .new, category: "General Epistles", chapterCount: 5),
        CanonicalBookSpec(bookNumber: 61, name: "2 Peter", shortName: "2Pet", testament: .new, category: "General Epistles", chapterCount: 3),
        CanonicalBookSpec(bookNumber: 62, name: "1 John", shortName: "1John", testament: .new, category: "General Epistles", chapterCount: 5),
        CanonicalBookSpec(bookNumber: 63, name: "2 John", shortName: "2John", testament: .new, category: "General Epistles", chapterCount: 1),
        CanonicalBookSpec(bookNumber: 64, name: "3 John", shortName: "3John", testament: .new, category: "General Epistles", chapterCount: 1),
        CanonicalBookSpec(bookNumber: 65, name: "Jude", shortName: "Jude", testament: .new, category: "General Epistles", chapterCount: 1),
        CanonicalBookSpec(bookNumber: 66, name: "Revelation", shortName: "Rev", testament: .new, category: "Apocalyptic", chapterCount: 22)
    ]

    public static let booksByNumber: [Int: CanonicalBookSpec] = Dictionary(
        uniqueKeysWithValues: books.map { ($0.bookNumber, $0) }
    )

    public static let allCanonicalChapters: [ChapterRef] = books.flatMap { book in
        (1...book.chapterCount).map {
            ChapterRef(bookNumber: book.bookNumber, bookName: book.name, chapterNumber: $0)
        }
    }

    public static func book(number: Int) -> CanonicalBookSpec? {
        booksByNumber[number]
    }

    public static func bookName(number: Int) -> String {
        booksByNumber[number]?.name ?? "Book \(number)"
    }

    public static func nextChapter(bookNumber: Int, chapterNumber: Int) -> ChapterRef? {
        guard let book = booksByNumber[bookNumber] else { return nil }
        if chapterNumber < book.chapterCount {
            return ChapterRef(bookNumber: bookNumber, bookName: book.name, chapterNumber: chapterNumber + 1)
        } else if let next = booksByNumber[bookNumber + 1] {
            return ChapterRef(bookNumber: next.bookNumber, bookName: next.name, chapterNumber: 1)
        }
        return nil
    }

    public static func previousChapter(bookNumber: Int, chapterNumber: Int) -> ChapterRef? {
        guard let book = booksByNumber[bookNumber] else { return nil }
        if chapterNumber > 1 {
            return ChapterRef(bookNumber: bookNumber, bookName: book.name, chapterNumber: chapterNumber - 1)
        } else if let prev = booksByNumber[bookNumber - 1] {
            return ChapterRef(bookNumber: prev.bookNumber, bookName: prev.name, chapterNumber: prev.chapterCount)
        }
        return nil
    }

    public static func formatChapterGroup(_ chapters: [ChapterRef]) -> String {
        guard let first = chapters.first else { return "" }
        var segments: [String] = []
        var currentBook = first.bookNumber
        var currentBookName = first.bookName
        var startCh = first.chapterNumber
        var prevCh = startCh

        func flush() {
            if startCh == prevCh {
                segments.append("\(currentBookName) \(startCh)")
            } else {
                segments.append("\(currentBookName) \(startCh)–\(prevCh)")
            }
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
        return segments.joined(separator: "; ")
    }
}
