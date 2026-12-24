import Foundation

public struct StudyGuideDayEntry: Codable, Sendable, Hashable {
    public let dayNumber: Int
    public let monthNumber: Int
    public let dayOfMonth: Int
    public let ntPassage: PassageRange
    public let otPassage: PassageRange
}

public enum StudyGuidePlanCatalog {
    public static let monthLengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

    public static let days: [StudyGuideDayEntry] = loadDays()

    private static func loadDays() -> [StudyGuideDayEntry] {
        let bundles = [Bundle.main, Bundle(for: BundleFinder.self)]
        for bundle in bundles {
            if let url = bundle.url(forResource: "study_guide_365", withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([StudyGuideDayEntry].self, from: data),
               decoded.count == 365 {
                return decoded
            }
        }
        return []
    }

    private final class BundleFinder {}
}
