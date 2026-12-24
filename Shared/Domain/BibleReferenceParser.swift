import Foundation

public struct ParsedBibleReference: Sendable, Equatable {
    public let bookNumber: Int
    public let bookName: String
    public let chapterNumber: Int?
    public let verseNumber: Int?
}

public enum BibleReferenceParser {
    private static let aliases: [String: Int] = {
        var map: [String: Int] = [:]
        for book in CanonicalBibleCatalog.books {
            let lower = book.name.lowercased()
            map[lower] = book.bookNumber
            map[lower.replacingOccurrences(of: " ", with: "")] = book.bookNumber
            map[book.shortName.lowercased()] = book.bookNumber
            map[book.shortName.lowercased().replacingOccurrences(of: " ", with: "")] = book.bookNumber
        }
        let extra: [String: Int] = [
            "gn": 1, "ge": 1, "ex": 2, "lv": 3, "nu": 4, "nm": 4, "dt": 5,
            "jos": 6, "jdg": 7, "jg": 7, "ru": 8,
            "1sa": 9, "1 samuel": 9, "i samuel": 9, "2sa": 10, "2 samuel": 10, "ii samuel": 10,
            "1ki": 11, "1 kings": 11, "i kings": 11, "2ki": 12, "2 kings": 12, "ii kings": 12,
            "1ch": 13, "2ch": 14, "ezr": 15, "ne": 16, "est": 17, "jb": 18,
            "psalm": 19, "psa": 19, "pss": 19, "prv": 20, "pr": 20, "pro": 20,
            "ecc": 21, "eccles": 21, "song of songs": 22, "sos": 22, "canticles": 22,
            "is": 23, "jr": 24, "la": 25, "ez": 26, "ezk": 26, "dn": 27, "da": 27,
            "ho": 28, "jl": 29, "am": 30, "ob": 31, "oba": 31, "jnh": 32, "jon": 32,
            "mi": 33, "na": 34, "hb": 35, "zep": 36, "hg": 37, "zec": 38, "ml": 39,
            "mt": 40, "mat": 40, "mk": 41, "mrk": 41, "lk": 42, "luk": 42,
            "jn": 43, "jhn": 43, "joh": 43, "ac": 44, "act": 44, "rm": 45, "ro": 45,
            "1co": 46, "2co": 47, "ga": 48, "ep": 49, "php": 50, "col": 51,
            "1th": 52, "2th": 53, "1ti": 54, "2ti": 55, "ti": 56, "tit": 56,
            "phm": 57, "heb": 58, "jm": 59, "ja": 59,
            "1pe": 60, "1pt": 60, "2pe": 61, "2pt": 61,
            "1jn": 62, "1jo": 62, "1 john": 62, "i john": 62,
            "2jn": 63, "2jo": 63, "2 john": 63, "ii john": 63,
            "3jn": 64, "3jo": 64, "3 john": 64, "iii john": 64,
            "jud": 65, "jde": 65, "re": 66, "rv": 66, "revelations": 66
        ]
        for (k, v) in extra { map[k] = v }
        return map
    }()

    public static func parse(_ input: String) -> ParsedBibleReference? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let pattern = #"^\s*([1-3]?\s*[a-zA-Z]+(?:\s+[a-zA-Z]+)*)\s*(?:(\d+)(?:\s*[:.\-]\s*(\d+))?)?\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let bookRange = Range(match.range(at: 1), in: trimmed)
        else {
            return nil
        }

        let bookRaw = String(trimmed[bookRange])
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")

        guard let bookNumber = aliases[bookRaw] ?? aliases[bookRaw.replacingOccurrences(of: " ", with: "")],
              let book = CanonicalBibleCatalog.book(number: bookNumber)
        else {
            return nil
        }

        let chapterNumber: Int? = Range(match.range(at: 2), in: trimmed).flatMap { Int(trimmed[$0]) }
        let verseNumber: Int? = Range(match.range(at: 3), in: trimmed).flatMap { Int(trimmed[$0]) }

        if let chapterNumber, chapterNumber < 1 || chapterNumber > book.chapterCount {
            return nil
        }

        return ParsedBibleReference(
            bookNumber: book.bookNumber,
            bookName: book.name,
            chapterNumber: chapterNumber,
            verseNumber: verseNumber
        )
    }
}
