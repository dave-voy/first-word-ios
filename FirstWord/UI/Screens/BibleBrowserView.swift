import SwiftUI

public struct BibleBrowserView: View {
    @Environment(AppState.self) private var appState

    @State private var searchQuery = ""
    @State private var searchResults: [BibleSearchHit] = []
    @State private var isSearching = false
    @State private var selectedTestament: Testament = .old
    @State private var selectedBookForChapters: CanonicalBookSpec?
    @State private var showBookmarksSheet = false

    public init() {}

    private var filteredBooks: [CanonicalBookSpec] {
        CanonicalBibleCatalog.books.filter { $0.testament == selectedTestament }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("BIBLE")
                                .font(FirstWordFont.serif(24, weight: .semibold))
                                .foregroundStyle(FirstWordColors.textPrimary)
                            Text("All 66 Books • 1,189 Chapters (\(appState.preferences.preferredTranslationId))")
                                .font(FirstWordFont.sans(12))
                                .foregroundStyle(FirstWordColors.textSecondary)
                        }
                        Spacer()
                        Button {
                            showBookmarksSheet = true
                        } label: {
                            Label("\(appState.bookmarks.count + appState.highlights.count)", systemImage: "bookmark.fill")
                                .font(FirstWordFont.sans(12, weight: .bold))
                                .foregroundStyle(FirstWordColors.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(FirstWordColors.primaryContainer, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(FirstWordColors.textSecondary)
                        TextField("Jump to ref (John 3:16) or search keyword...", text: $searchQuery)
                            .font(FirstWordFont.sans(14.5))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        if !searchQuery.isEmpty {
                            Button {
                                searchQuery = ""
                                searchResults = []
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FirstWordColors.textSecondary)
                            }
                        }
                    }
                    .padding(11)
                    .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FirstWordColors.outline, lineWidth: 1))

                    if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Picker("Testament", selection: $selectedTestament) {
                            Text("Old Testament (39)").tag(Testament.old)
                            Text("New Testament (27)").tag(Testament.new)
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)

                if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    searchResultsList
                } else {
                    booksList
                }
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .sheet(item: $selectedBookForChapters) { book in
                chapterGridSheet(book)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showBookmarksSheet) {
                bookmarksAndHighlightsSheet
            }
            .task(id: searchQuery) {
                let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !q.isEmpty else {
                    searchResults = []
                    return
                }
                isSearching = true
                try? await Task.sleep(for: .milliseconds(160))
                if !Task.isCancelled {
                    searchResults = (try? await BibleDatabase.shared.searchVerses(
                        translationId: appState.preferences.preferredTranslationId,
                        query: q
                    )) ?? []
                    isSearching = false
                }
            }
        }
    }

    private var booksList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(filteredBooks) { book in
                    Button {
                        selectedBookForChapters = book
                    } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(genreAccent(book.category))
                                .frame(width: 5, height: 38)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(book.name)
                                    .font(FirstWordFont.serif(17.5, weight: .semibold))
                                    .foregroundStyle(FirstWordColors.textPrimary)
                                Text("\(book.category) • \(book.chapterCount) chapters")
                                    .font(FirstWordFont.sans(12))
                                    .foregroundStyle(FirstWordColors.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(FirstWordColors.textSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 15))
                        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(FirstWordColors.outline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
    }

    private var searchResultsList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if isSearching {
                    ProgressView("Searching Scripture...")
                        .padding(.top, 36)
                } else if searchResults.isEmpty {
                    Text("No verses matched “\(searchQuery)”.")
                        .font(FirstWordFont.sans(14))
                        .foregroundStyle(FirstWordColors.textSecondary)
                        .padding(.top, 40)
                } else {
                    ForEach(searchResults) { hit in
                        Button {
                            appState.activeReadingRoute = ReadingRoute.chapter(
                                bookNumber: hit.bookNumber,
                                chapterNumber: hit.chapterNumber,
                                targetVerse: hit.verseNumber
                            )
                        } label: {
                            EditorialCard {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(hit.referenceLabel)
                                        .font(FirstWordFont.sans(12.5, weight: .bold))
                                        .foregroundStyle(FirstWordColors.secondary)
                                    Text(hit.text)
                                        .font(FirstWordFont.serif(15.5))
                                        .foregroundStyle(FirstWordColors.textPrimary)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
    }

    private func chapterGridSheet(_ book: CanonicalBookSpec) -> some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                    ForEach(1...book.chapterCount, id: \.self) { ch in
                        Button {
                            selectedBookForChapters = nil
                            appState.activeReadingRoute = ReadingRoute.chapter(bookNumber: book.bookNumber, chapterNumber: ch)
                        } label: {
                            Text("\(ch)")
                                .font(FirstWordFont.sans(15, weight: .semibold))
                                .foregroundStyle(FirstWordColors.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(FirstWordColors.outline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
            }
            .background(FirstWordColors.background)
            .navigationTitle("\(book.name) (\(book.chapterCount))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { selectedBookForChapters = nil }
                }
            }
        }
    }

    private var bookmarksAndHighlightsSheet: some View {
        NavigationStack {
            List {
                Section("Bookmarks (\(appState.bookmarks.count))") {
                    if appState.bookmarks.isEmpty {
                        Text("Tap any verse while reading to save a bookmark.")
                            .foregroundStyle(FirstWordColors.textSecondary)
                    } else {
                        ForEach(appState.bookmarks) { bm in
                            Button {
                                showBookmarksSheet = false
                                appState.activeReadingRoute = ReadingRoute.chapter(
                                    bookNumber: bm.bookNumber,
                                    chapterNumber: bm.chapterNumber,
                                    targetVerse: bm.verseNumber
                                )
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(bm.referenceLabel)
                                        .font(FirstWordFont.sans(14.5, weight: .semibold))
                                    if !bm.note.isEmpty {
                                        Text(bm.note).font(FirstWordFont.sans(12)).foregroundStyle(FirstWordColors.textSecondary)
                                    }
                                }
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task {
                                        try? await UserDatabase.shared.deleteBookmark(id: bm.id)
                                        await appState.reloadAll()
                                    }
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                        }
                    }
                }

                Section("Highlights (\(appState.highlights.count))") {
                    if appState.highlights.isEmpty {
                        Text("No highlighted verses yet.")
                            .foregroundStyle(FirstWordColors.textSecondary)
                    } else {
                        ForEach(appState.highlights) { hl in
                            Button {
                                showBookmarksSheet = false
                                appState.activeReadingRoute = ReadingRoute.chapter(
                                    bookNumber: hl.bookNumber,
                                    chapterNumber: hl.chapterNumber,
                                    targetVerse: hl.verseNumber
                                )
                            } label: {
                                HStack {
                                    Text("\(CanonicalBibleCatalog.bookName(number: hl.bookNumber)) \(hl.chapterNumber):\(hl.verseNumber)")
                                        .font(FirstWordFont.sans(14.5, weight: .semibold))
                                    Spacer()
                                    Text(hl.colorName)
                                        .font(FirstWordFont.sans(12))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Saved Passages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showBookmarksSheet = false }
                }
            }
        }
    }

    private func genreAccent(_ category: String) -> Color {
        switch category {
        case "Pentateuch": return FirstWordColors.deepForestGreen
        case "History", "Church History": return FirstWordColors.forestGreenLight
        case "Poetry & Wisdom": return FirstWordColors.mutedGold
        case "Major Prophets", "Minor Prophets": return FirstWordColors.errorCrimson
        case "Gospels": return FirstWordColors.completedGreen
        default: return FirstWordColors.softGoldBright
        }
    }
}
