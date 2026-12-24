import SwiftUI
import UIKit

public struct ReadingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemColorScheme

    public let route: ReadingRoute

    @State private var sections: [BibleChapterSection] = []
    @State private var isLoading = true
    @State private var selectedVerse: BibleVerseRecord?
    @State private var showTypographySheet = false
    @State private var showAudioSheet = false
    @State private var isCompleted = false
    @State private var activePassageIndex: Int?
    @State private var dayPassages: [PassageAssignmentState] = []

    public init(route: ReadingRoute) {
        self.route = route
    }

    private var isDark: Bool {
        if let override = appState.colorSchemeOverride {
            return override == .dark
        }
        return systemColorScheme == .dark
    }

    private var flatVerses: [BibleVerseRecord] {
        sections.flatMap(\.verses)
    }

    private var highlightMap: [String: HighlightRecord] {
        Dictionary(uniqueKeysWithValues: appState.highlights.map { ($0.key, $0) })
    }

    private var bookmarkKeys: Set<String> {
        Set(appState.bookmarks.map { "\($0.bookNumber):\($0.chapterNumber):\($0.verseNumber)" })
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            headerBanner

                            if isLoading {
                                ProgressView("Loading Scripture...")
                                    .frame(maxWidth: .infinity, minHeight: 240)
                            } else {
                                ForEach(sections) { section in
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text("\(CanonicalBibleCatalog.bookName(number: route.bookNumber).uppercased()) CHAPTER \(section.chapterNumber)")
                                            .font(FirstWordFont.sans(11.5, weight: .bold))
                                            .tracking(1.1)
                                            .foregroundStyle(FirstWordColors.secondary)
                                            .padding(.top, 8)

                                        ForEach(section.verses) { verse in
                                            verseRow(verse)
                                                .id("\(verse.chapterNumber):\(verse.verseNumber)")
                                        }
                                    }
                                }

                                completionSection
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                    .onChange(of: isLoading) { _, done in
                        if !done, let targetV = route.targetVerse {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                withAnimation {
                                    proxy.scrollTo("\(route.startChapter):\(targetV)", anchor: .top)
                                }
                            }
                        }
                    }
                }

                bottomDock
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        appState.audioPlayer.stop()
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(FirstWordFont.sans(14.5, weight: .semibold))
                        .foregroundStyle(FirstWordColors.primary)
                    }
                }
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(route.displayTitle)
                            .font(FirstWordFont.serif(16, weight: .semibold))
                            .foregroundStyle(FirstWordColors.textPrimary)
                        Text(appState.preferences.preferredTranslationId)
                            .font(FirstWordFont.sans(10.5, weight: .bold))
                            .foregroundStyle(FirstWordColors.secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button {
                            showAudioSheet = true
                        } label: {
                            Image(systemName: appState.audioPlayer.isPlaying ? "speaker.wave.2.fill" : "headphones")
                                .foregroundStyle(FirstWordColors.primary)
                        }
                        Button {
                            showTypographySheet = true
                        } label: {
                            Image(systemName: "textformat.size")
                                .foregroundStyle(FirstWordColors.primary)
                        }
                    }
                }
            }
            .sheet(item: $selectedVerse) { verse in
                verseActionSheet(verse)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showTypographySheet) {
                typographySheet
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showAudioSheet) {
                audioSheet
                    .presentationDetents([.height(290)])
            }
            .task(id: route.id) {
                await loadPassage()
            }
        }
    }

    private var headerBanner: some View {
        EditorialCard(background: FirstWordColors.primaryContainer.opacity(0.6)) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    if let day = route.dayNumber {
                        Text(String(format: "DAY %03d STUDY PORTION", day))
                            .font(FirstWordFont.sans(10.5, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(FirstWordColors.secondary)
                    }
                    Text(route.displayTitle)
                        .font(FirstWordFont.serif(24, weight: .semibold))
                        .foregroundStyle(FirstWordColors.textPrimary)
                }
                Spacer()
                Button {
                    Task { await toggleCompletion() }
                } label: {
                    Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isCompleted ? FirstWordColors.completedGreen : FirstWordColors.outline)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func verseRow(_ verse: BibleVerseRecord) -> some View {
        let key = "\(verse.bookNumber):\(verse.chapterNumber):\(verse.verseNumber)"
        let hl = highlightMap[key]
        let isBookmarked = bookmarkKeys.contains(key)
        let isSpoken = appState.audioPlayer.isPlaying &&
            flatVerses.indices.contains(appState.audioPlayer.currentVerseIndex) &&
            flatVerses[appState.audioPlayer.currentVerseIndex].id == verse.id

        let bgColor: Color = if let hl {
            FirstWordColors.highlightColor(name: hl.colorName, isDark: isDark)
        } else if isSpoken {
            FirstWordColors.secondary.opacity(0.18)
        } else {
            .clear
        }

        return Button {
            selectedVerse = verse
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(verse.verseNumber)")
                    .font(FirstWordFont.sans(11.5, weight: .bold))
                    .foregroundStyle(FirstWordColors.secondary)
                    .frame(minWidth: 22, alignment: .trailing)

                Text(verse.text)
                    .font(
                        appState.preferences.readerUseSerif
                            ? FirstWordFont.serif(appState.preferences.readerFontSizePt)
                            : FirstWordFont.sans(appState.preferences.readerFontSizePt)
                    )
                    .lineSpacing((appState.preferences.readerLineSpacing - 1.0) * appState.preferences.readerFontSizePt)
                    .foregroundStyle(FirstWordColors.textPrimary)
                    .multilineTextAlignment(.leading)

                if isBookmarked {
                    Image(systemName: "bookmark.fill")
                        .font(.caption)
                        .foregroundStyle(FirstWordColors.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bgColor, in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private var completionSection: some View {
        VStack(spacing: 12) {
            Divider().padding(.vertical, 8)
            Button {
                Task { await toggleCompletion() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: isCompleted ? "checkmark.circle.fill" : "checkmark.circle")
                    Text(isCompleted ? "Marked Complete" : "Mark Reading as Completed")
                        .font(FirstWordFont.sans(15.5, weight: .bold))
                }
                .foregroundStyle(isCompleted ? FirstWordColors.completedGreen : FirstWordColors.warmIvory)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    isCompleted ? FirstWordColors.primaryContainer : FirstWordColors.deepForestGreen,
                    in: RoundedRectangle(cornerRadius: 14)
                )
            }
            .buttonStyle(.plain)

            // If viewing a paired Study Guide day, offer quick jump to the sibling portion (NT <-> OT)
            if let sIdx = activePassageIndex, dayPassages.count > 1 {
                let siblingIdx = (sIdx + 1) % dayPassages.count
                let sibling = dayPassages[siblingIdx]
                Button {
                    appState.activeReadingRoute = ReadingRoute.fromPassage(sibling)
                } label: {
                    HStack {
                        SectionBadge(section: sibling.section)
                        Text("Open Today's \(sibling.section.badge) Reading: \(sibling.displayTitle)")
                            .font(FirstWordFont.sans(13.5, weight: .semibold))
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .foregroundStyle(FirstWordColors.primary)
                    .padding(14)
                    .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FirstWordColors.outline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 12)
    }

    private var bottomDock: some View {
        HStack {
            if route.dayNumber == nil {
                Button {
                    if let prev = CanonicalBibleCatalog.previousChapter(bookNumber: route.bookNumber, chapterNumber: route.startChapter) {
                        appState.activeReadingRoute = ReadingRoute.chapter(bookNumber: prev.bookNumber, chapterNumber: prev.chapterNumber)
                    }
                } label: {
                    Label("Prev Chapter", systemImage: "chevron.left")
                        .font(FirstWordFont.sans(13, weight: .semibold))
                }
                .disabled(CanonicalBibleCatalog.previousChapter(bookNumber: route.bookNumber, chapterNumber: route.startChapter) == nil)
            } else {
                Text(isCompleted ? "Completed" : "In Progress")
                    .font(FirstWordFont.sans(12.5, weight: .semibold))
                    .foregroundStyle(isCompleted ? FirstWordColors.completedGreen : FirstWordColors.secondary)
            }

            Spacer()

            Button {
                if appState.audioPlayer.isPlaying || appState.audioPlayer.isPaused {
                    appState.audioPlayer.togglePlayPause()
                } else {
                    appState.audioPlayer.play(
                        verses: flatVerses,
                        title: route.displayTitle,
                        rate: appState.preferences.audioSpeechRate,
                        pitch: appState.preferences.audioPitch
                    )
                }
            } label: {
                Label(
                    appState.audioPlayer.isPlaying ? "Pause Audio" : "Listen",
                    systemImage: appState.audioPlayer.isPlaying ? "pause.fill" : "play.fill"
                )
                .font(FirstWordFont.sans(13, weight: .bold))
                .foregroundStyle(FirstWordColors.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(FirstWordColors.primaryContainer, in: Capsule())
            }

            if route.dayNumber == nil {
                Spacer()
                Button {
                    if let next = CanonicalBibleCatalog.nextChapter(bookNumber: route.bookNumber, chapterNumber: route.endChapter) {
                        appState.activeReadingRoute = ReadingRoute.chapter(bookNumber: next.bookNumber, chapterNumber: next.chapterNumber)
                    }
                } label: {
                    Label("Next", systemImage: "chevron.right")
                        .font(FirstWordFont.sans(13, weight: .semibold))
                }
                .disabled(CanonicalBibleCatalog.nextChapter(bookNumber: route.bookNumber, chapterNumber: route.endChapter) == nil)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func verseActionSheet(_ verse: BibleVerseRecord) -> some View {
        let ref = "\(CanonicalBibleCatalog.bookName(number: verse.bookNumber)) \(verse.chapterNumber):\(verse.verseNumber)"
        let shareText = "“\(verse.text)” — \(ref) (\(verse.translationId))"
        let key = "\(verse.bookNumber):\(verse.chapterNumber):\(verse.verseNumber)"
        let isBookmarked = bookmarkKeys.contains(key)

        return NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(ref)
                    .font(FirstWordFont.serif(20, weight: .semibold))
                    .foregroundStyle(FirstWordColors.primary)
                Text(verse.text)
                    .font(FirstWordFont.serif(15.5))
                    .foregroundStyle(FirstWordColors.textSecondary)
                    .lineLimit(4)

                Text("HIGHLIGHT COLOR")
                    .font(FirstWordFont.sans(11, weight: .bold))
                    .foregroundStyle(FirstWordColors.textSecondary)

                HStack(spacing: 12) {
                    ForEach([
                        ("Gold", Int64(0xFFF3E2A6)),
                        ("Sage", Int64(0xFFD2E5D8)),
                        ("Sky", Int64(0xFFD6E4EE)),
                        ("Rose", Int64(0xFFF0D7D5))
                    ], id: \.0) { name, hex in
                        Button {
                            Task {
                                try? await UserDatabase.shared.setHighlight(
                                    bookNumber: verse.bookNumber,
                                    chapterNumber: verse.chapterNumber,
                                    verseNumber: verse.verseNumber,
                                    colorHex: hex,
                                    colorName: name
                                )
                                await appState.reloadAll()
                                selectedVerse = nil
                            }
                        } label: {
                            Circle()
                                .fill(FirstWordColors.highlightColor(name: name, isDark: isDark))
                                .frame(width: 36, height: 36)
                                .overlay(Circle().strokeBorder(FirstWordColors.outline, lineWidth: 1))
                        }
                    }

                    Button("Clear") {
                        Task {
                            try? await UserDatabase.shared.removeHighlight(
                                bookNumber: verse.bookNumber,
                                chapterNumber: verse.chapterNumber,
                                verseNumber: verse.verseNumber
                            )
                            await appState.reloadAll()
                            selectedVerse = nil
                        }
                    }
                    .font(FirstWordFont.sans(13, weight: .semibold))
                    .foregroundStyle(FirstWordColors.textSecondary)
                }

                Divider()

                HStack(spacing: 16) {
                    Button {
                        Task {
                            _ = try? await UserDatabase.shared.toggleBookmark(
                                bookNumber: verse.bookNumber,
                                chapterNumber: verse.chapterNumber,
                                verseNumber: verse.verseNumber,
                                label: ref
                            )
                            await appState.reloadAll()
                            selectedVerse = nil
                        }
                    } label: {
                        Label(isBookmarked ? "Bookmarked" : "Bookmark", systemImage: isBookmarked ? "bookmark.fill" : "bookmark")
                    }

                    Button {
                        UIPasteboard.general.string = shareText
                        selectedVerse = nil
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }

                    ShareLink(item: shareText) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }
                .font(FirstWordFont.sans(14, weight: .semibold))
                .foregroundStyle(FirstWordColors.primary)

                Spacer()
            }
            .padding(20)
            .background(FirstWordColors.background)
        }
    }

    private var typographySheet: some View {
        NavigationStack {
            Form {
                Section("Font Size & Line Spacing") {
                    VStack(alignment: .leading) {
                        Text("Text Size: \(Int(appState.preferences.readerFontSizePt)) pt")
                        Slider(
                            value: Binding(
                                get: { appState.preferences.readerFontSizePt },
                                set: { val in Task { await appState.updatePreferences { $0.readerFontSizePt = val } } }
                            ),
                            in: 15...30,
                            step: 1
                        )
                    }
                    VStack(alignment: .leading) {
                        Text(String(format: "Line Spacing: %.2fx", appState.preferences.readerLineSpacing))
                        Slider(
                            value: Binding(
                                get: { appState.preferences.readerLineSpacing },
                                set: { val in Task { await appState.updatePreferences { $0.readerLineSpacing = val } } }
                            ),
                            in: 1.2...1.85,
                            step: 0.05
                        )
                    }
                    Toggle(
                        "Classic Serif (Lora)",
                        isOn: Binding(
                            get: { appState.preferences.readerUseSerif },
                            set: { val in Task { await appState.updatePreferences { $0.readerUseSerif = val } } }
                        )
                    )
                }

                Section("Appearance") {
                    Picker(
                        "Theme",
                        selection: Binding(
                            get: { appState.preferences.themeMode },
                            set: { val in Task { await appState.updatePreferences { $0.themeMode = val } } }
                        )
                    ) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                }
            }
            .navigationTitle("Reading Typography")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showTypographySheet = false }
                }
            }
        }
    }

    private var audioSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("OFFLINE AUDIO SCRIPTURE")
                .font(FirstWordFont.sans(11.5, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(FirstWordColors.secondary)
            Text(route.displayTitle)
                .font(FirstWordFont.serif(20, weight: .semibold))
            Text("Uses iOS on-device speech synthesis with background playback and Lock Screen media controls.")
                .font(FirstWordFont.sans(12.5))
                .foregroundStyle(FirstWordColors.textSecondary)

            VStack(alignment: .leading) {
                Text(String(format: "Speaking Rate: %.2f", appState.preferences.audioSpeechRate))
                    .font(FirstWordFont.sans(13, weight: .semibold))
                Slider(
                    value: Binding(
                        get: { appState.preferences.audioSpeechRate },
                        set: { rate in
                            Task { await appState.updatePreferences { $0.audioSpeechRate = rate } }
                            appState.audioPlayer.updateRate(rate)
                        }
                    ),
                    in: 0.35...0.65
                )
            }

            HStack(spacing: 12) {
                Button {
                    if appState.audioPlayer.isPlaying || appState.audioPlayer.isPaused {
                        appState.audioPlayer.togglePlayPause()
                    } else {
                        appState.audioPlayer.play(
                            verses: flatVerses,
                            title: route.displayTitle,
                            rate: appState.preferences.audioSpeechRate,
                            pitch: appState.preferences.audioPitch
                        )
                    }
                } label: {
                    Label(appState.audioPlayer.isPlaying ? "Pause" : "Play", systemImage: appState.audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(FirstWordFont.sans(14.5, weight: .bold))
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(FirstWordColors.deepForestGreen, in: RoundedRectangle(cornerRadius: 12))
                }

                Button("Stop") {
                    appState.audioPlayer.stop()
                }
                .font(FirstWordFont.sans(14.5, weight: .semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(FirstWordColors.surfaceElevated, in: RoundedRectangle(cornerRadius: 12))
            }
            Spacer()
        }
        .padding(20)
    }

    private func loadPassage() async {
        isLoading = true
        let range = PassageRange(
            section: .read,
            bookNumber: route.bookNumber,
            bookName: CanonicalBibleCatalog.bookName(number: route.bookNumber),
            startChapter: route.startChapter,
            startVerse: route.startVerse,
            endChapter: route.endChapter,
            endVerse: route.endVerse,
            displayTitle: route.displayTitle
        )
        let fetched = (try? await BibleDatabase.shared.passageChapters(
            translationId: appState.preferences.preferredTranslationId,
            passage: range
        )) ?? []
        self.sections = fetched
        await appState.markPassageOpened(route: route)

        if let dayNum = route.dayNumber, let sIdx = route.sectionIndex {
            self.activePassageIndex = sIdx
            let day = appState.dashboard?.assignments.first(where: { $0.dayNumber == dayNum })
            self.dayPassages = day?.passages ?? []
            self.isCompleted = day?.passages.first(where: { $0.sectionIndex == sIdx })?.status == .completed
        } else {
            let map = (try? await UserDatabase.shared.fetchChapterProgressMap()) ?? [:]
            self.isCompleted = map["\(route.bookNumber):\(route.startChapter)"]?.status == .completed
        }
        isLoading = false
    }

    private func toggleCompletion() async {
        let next = !isCompleted
        isCompleted = next
        if let dayNum = route.dayNumber, let sIdx = route.sectionIndex {
            await appState.setPassageCompleted(dayNumber: dayNum, sectionIndex: sIdx, completed: next)
        } else {
            try? await UserDatabase.shared.setChapterCompleted(
                bookNumber: route.bookNumber,
                chapterNumber: route.startChapter,
                completed: next
            )
            await appState.reloadAll()
        }
    }
}
