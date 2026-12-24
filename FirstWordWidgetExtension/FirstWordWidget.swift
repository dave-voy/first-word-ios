import AppIntents
import SwiftUI
import WidgetKit

struct FirstWordTimelineEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetDailySnapshot
}

struct FirstWordProvider: TimelineProvider {
    func placeholder(in context: Context) -> FirstWordTimelineEntry {
        FirstWordTimelineEntry(date: Date(), snapshot: WidgetSnapshotStore.fallbackSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (FirstWordTimelineEntry) -> Void) {
        completion(FirstWordTimelineEntry(date: Date(), snapshot: WidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FirstWordTimelineEntry>) -> Void) {
        let snap = WidgetSnapshotStore.load()
        let entry = FirstWordTimelineEntry(date: Date(), snapshot: snap)
        let tomorrow = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        let refresh = Calendar.current.date(byAdding: .minute, value: 5, to: tomorrow) ?? tomorrow
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

struct FirstWordWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: FirstWordTimelineEntry

    private var snap: WidgetDailySnapshot { entry.snapshot }
    private var completedCount: Int { snap.passages.filter(\.isCompleted).count }
    private var totalCount: Int { max(1, snap.passages.count) }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            lockScreenRectangular
        case .accessoryInline:
            lockScreenInline
        case .accessoryCircular:
            lockScreenCircular
        case .systemSmall:
            homeSmallWidget
        case .systemMedium:
            homeMediumWidget
        default:
            homeMediumWidget
        }
    }

    // MARK: - iPhone Lock Screen Widgets (iOS 16+)

    private var lockScreenRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(String(format: "FIRST WORD • D%03d", snap.dayNumber))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(0.5)
                Spacer()
                Text("\(completedCount)/\(totalCount)")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.secondary)

            ForEach(Array(snap.passages.prefix(2)), id: \.sectionIndex) { p in
                HStack(spacing: 4) {
                    Image(systemName: p.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 10))
                    Text("\(p.sectionBadge):")
                        .font(.system(size: 11, weight: .bold))
                    Text(p.displayTitle)
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(URL(string: "\(FirstWordSharedConstants.urlScheme)://today"))
        .containerBackground(for: .widget) { Color.clear }
    }

    private var lockScreenInline: some View {
        let joined = snap.passages.map(\.displayTitle).joined(separator: " • ")
        return Label {
            Text(joined.isEmpty ? "FIRST WORD Day \(snap.dayNumber)" : joined)
        } icon: {
            Image(systemName: "book.closed.fill")
        }
        .widgetURL(URL(string: "\(FirstWordSharedConstants.urlScheme)://today"))
        .containerBackground(for: .widget) { Color.clear }
    }

    private var lockScreenCircular: some View {
        Gauge(value: Double(completedCount), in: 0...Double(totalCount)) {
            Text("D\(snap.dayNumber)")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Text("\(completedCount)/\(totalCount)")
                    .font(.system(size: 13, weight: .bold))
                Text("D\(snap.dayNumber)")
                    .font(.system(size: 8, weight: .medium))
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetURL(URL(string: "\(FirstWordSharedConstants.urlScheme)://today"))
        .containerBackground(for: .widget) { Color.clear }
    }

    // MARK: - Home Screen Sanctuary Widgets

    private var homeSmallWidget: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("FIRST WORD")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.843, green: 0.729, blue: 0.478))
                Spacer()
                Text(String(format: "D%03d", snap.dayNumber))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910).opacity(0.8))
            }

            Spacer()

            ForEach(Array(snap.passages.prefix(2)), id: \.sectionIndex) { p in
                HStack(spacing: 5) {
                    Image(systemName: p.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11))
                        .foregroundStyle(p.isCompleted ? Color(red: 0.576, green: 0.741, blue: 0.655) : Color(red: 0.843, green: 0.729, blue: 0.478))
                    Text(p.displayTitle)
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910))
                        .lineLimit(1)
                }
            }

            Text(String(format: "%.0f%% Annual", snap.annualPercent))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910).opacity(0.7))
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "\(FirstWordSharedConstants.urlScheme)://today"))
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.082, green: 0.224, blue: 0.176),
                    Color(red: 0.047, green: 0.137, blue: 0.106)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var homeMediumWidget: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(format: "FIRST WORD  •  DAY %03d / 365", snap.dayNumber))
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.843, green: 0.729, blue: 0.478))
                Spacer()
                Text(snap.translationCode)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.14), in: Capsule())
            }

            Text("“\(snap.verseExcerpt)”")
                .font(.system(size: 12.5, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910).opacity(0.9))
                .lineLimit(2)

            Spacer(minLength: 2)

            HStack(spacing: 8) {
                ForEach(Array(snap.passages.prefix(2)), id: \.sectionIndex) { p in
                    HStack(spacing: 6) {
                        Button(intent: ToggleTodayPassageIntent(dayNumber: snap.dayNumber, sectionIndex: p.sectionIndex)) {
                            Image(systemName: p.isCompleted ? "checkmark.square.fill" : "square")
                                .font(.system(size: 15))
                                .foregroundStyle(p.isCompleted ? Color(red: 0.576, green: 0.741, blue: 0.655) : Color(red: 0.843, green: 0.729, blue: 0.478))
                        }
                        .buttonStyle(.plain)

                        Link(destination: deepLinkURL(for: p, dayNumber: snap.dayNumber)) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(p.sectionBadge)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Color(red: 0.843, green: 0.729, blue: 0.478))
                                Text(p.displayTitle)
                                    .font(.system(size: 12.5, weight: .semibold, design: .serif))
                                    .foregroundStyle(Color(red: 0.965, green: 0.949, blue: 0.910))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.082, green: 0.224, blue: 0.176),
                    Color(red: 0.047, green: 0.137, blue: 0.106)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func deepLinkURL(for p: WidgetPassageSnapshot, dayNumber: Int) -> URL {
        var comps = URLComponents()
        comps.scheme = FirstWordSharedConstants.urlScheme
        comps.host = "reading"
        var items = [
            URLQueryItem(name: "book", value: "\(p.bookNumber)"),
            URLQueryItem(name: "sc", value: "\(p.startChapter)"),
            URLQueryItem(name: "ec", value: "\(p.endChapter)"),
            URLQueryItem(name: "day", value: "\(dayNumber)"),
            URLQueryItem(name: "section", value: "\(p.sectionIndex)"),
            URLQueryItem(name: "title", value: p.displayTitle)
        ]
        if let sv = p.startVerse { items.append(URLQueryItem(name: "sv", value: "\(sv)")) }
        if let ev = p.endVerse { items.append(URLQueryItem(name: "ev", value: "\(ev)")) }
        comps.queryItems = items
        return comps.url ?? URL(string: "\(FirstWordSharedConstants.urlScheme)://today")!
    }
}

@main
struct FirstWordWidget: Widget {
    let kind: String = "FirstWordScriptureWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FirstWordProvider()) { entry in
            FirstWordWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("FIRST WORD Daily Scripture")
        .description("View today's paired New & Old Testament readings directly on your iPhone Lock Screen or Home Screen.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
            .systemSmall,
            .systemMedium
        ])
    }
}
