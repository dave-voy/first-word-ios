import CryptoKit
import Foundation

public struct DownloadableTranslationCatalogEntry: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let code: String
    public let name: String
    public let language: String
    public let licenseName: String
    public let licenseDetails: String
    public let sourceUrl: String
    public let verseCount: Int
    public let checksumSha256: String
}

private struct ScrollmapperBiblePayload: Codable {
    let translation: String?
    let books: [ScrollmapperBook]
}

private struct ScrollmapperBook: Codable {
    let name: String
    let chapters: [ScrollmapperChapter]
}

private struct ScrollmapperChapter: Codable {
    let chapter: Int
    let verses: [ScrollmapperVerse]
}

private struct ScrollmapperVerse: Codable {
    let verse: Int
    let text: String
}

public enum TranslationDownloadService {
    public static func loadDownloadableCatalog() -> [DownloadableTranslationCatalogEntry] {
        guard let url = Bundle.main.url(forResource: "downloadable_catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([DownloadableTranslationCatalogEntry].self, from: data)
        else {
            return []
        }
        return list
    }

    public static func downloadAndInstall(_ entry: DownloadableTranslationCatalogEntry) async throws {
        guard let url = URL(string: entry.sourceUrl) else {
            throw BibleDatabaseError.invalidTranslationPayload("Invalid download URL for \(entry.code)")
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw BibleDatabaseError.invalidTranslationPayload("Download failed with HTTP \(http.statusCode)")
        }

        if !entry.checksumSha256.isEmpty {
            let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            guard hash == entry.checksumSha256.lowercased() else {
                throw BibleDatabaseError.invalidTranslationPayload("Checksum verification failed for \(entry.code).")
            }
        }

        let decoded = try JSONDecoder().decode(ScrollmapperBiblePayload.self, from: data)
        var parsedBooks: [(bookNumber: Int, chapters: [(chapterNumber: Int, verses: [(verseNumber: Int, text: String)])])] = []
        for (idx, book) in decoded.books.enumerated() {
            let bookNumber = CanonicalBibleCatalog.books.first(where: {
                $0.name.caseInsensitiveCompare(book.name) == .orderedSame
            })?.bookNumber ?? (idx + 1)
            let chapters = book.chapters.map { ch in
                (
                    chapterNumber: ch.chapter,
                    verses: ch.verses.map { ($0.verse, $0.text) }
                )
            }
            parsedBooks.append((bookNumber: bookNumber, chapters: chapters))
        }

        let info = BibleTranslationInfo(
            id: entry.id,
            code: entry.code,
            name: entry.name,
            language: entry.language,
            licenseName: entry.licenseName,
            licenseDetails: entry.licenseDetails,
            sourceUrl: entry.sourceUrl,
            verseCount: entry.verseCount,
            isBundled: false,
            isInstalled: true
        )
        try await BibleDatabase.shared.installDownloadedTranslation(meta: info, books: parsedBooks)
    }
}
