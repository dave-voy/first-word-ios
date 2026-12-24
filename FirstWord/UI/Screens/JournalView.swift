import SwiftUI
import UniformTypeIdentifiers

public struct MarkdownExportDocument: FileDocument {
    public static var readableContentTypes: [UTType] { [.plainText] }
    public var text: String

    public init(text: String) {
        self.text = text
    }

    public init(configuration: ReadConfiguration) throws {
        self.text = String(data: configuration.file.regularFileContents ?? Data(), encoding: .utf8) ?? ""
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

public struct JournalView: View {
    @Environment(AppState.self) private var appState

    @State private var searchQuery = ""
    @State private var showingEditor = false
    @State private var editingEntry: JournalEntryRecord?
    @State private var showExporter = false
    @State private var exportDocument = MarkdownExportDocument(text: "")

    public init() {}

    private var displayedEntries: [JournalEntryRecord] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return appState.journalEntries }
        return appState.journalEntries.filter {
            $0.title.lowercased().contains(q) ||
                $0.content.lowercased().contains(q) ||
                $0.referenceLabel.lowercased().contains(q)
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SPIRITUAL JOURNAL")
                                .font(FirstWordFont.serif(22, weight: .semibold))
                            Label("Stored strictly on this iPhone", systemImage: "lock.fill")
                                .font(FirstWordFont.sans(11.5))
                                .foregroundStyle(FirstWordColors.textSecondary)
                        }
                        Spacer()
                        Button {
                            Task {
                                let md = (try? await BackupManager.exportJournalMarkdown()) ?? ""
                                exportDocument = MarkdownExportDocument(text: md)
                                showExporter = true
                            }
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.body.bold())
                                .foregroundStyle(FirstWordColors.primary)
                                .padding(9)
                                .background(FirstWordColors.primaryContainer, in: Circle())
                        }
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(FirstWordColors.textSecondary)
                        TextField("Search reflections & Scripture notes...", text: $searchQuery)
                            .font(FirstWordFont.sans(14))
                    }
                    .padding(10)
                    .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FirstWordColors.outline, lineWidth: 1))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)

                if displayedEntries.isEmpty {
                    ScrollView {
                        EditorialCard(background: FirstWordColors.surfaceElevated) {
                            VStack(spacing: 12) {
                                Image(systemName: "pencil.and.outline")
                                    .font(.largeTitle)
                                    .foregroundStyle(FirstWordColors.secondary)
                                Text("Reflect on Today's Word")
                                    .font(FirstWordFont.serif(20, weight: .semibold))
                                Text("Capture what stood out, truths learned about God, or prayers sparked by today's Scripture. Entries never leave your device.")
                                    .font(FirstWordFont.sans(13.5))
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(FirstWordColors.textSecondary)
                                Button("Write First Reflection") {
                                    editingEntry = nil
                                    showingEditor = true
                                }
                                .font(FirstWordFont.sans(14, weight: .bold))
                                .foregroundStyle(FirstWordColors.warmIvory)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 11)
                                .background(FirstWordColors.deepForestGreen, in: Capsule())
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(18)
                    }
                } else {
                    List {
                        ForEach(displayedEntries) { entry in
                            Button {
                                editingEntry = entry
                                showingEditor = true
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(entry.title.isEmpty ? "Reflection" : entry.title)
                                            .font(FirstWordFont.serif(17.5, weight: .semibold))
                                            .foregroundStyle(FirstWordColors.textPrimary)
                                        Spacer()
                                        if let day = entry.readingDayNumber {
                                            Text(String(format: "Day %03d", day))
                                                .font(FirstWordFont.sans(11, weight: .bold))
                                                .foregroundStyle(FirstWordColors.secondary)
                                        }
                                    }
                                    if !entry.referenceLabel.isEmpty {
                                        Text(entry.referenceLabel)
                                            .font(FirstWordFont.sans(12, weight: .semibold))
                                            .foregroundStyle(FirstWordColors.primary)
                                    }
                                    if !entry.promptUsed.isEmpty {
                                        Text(entry.promptUsed)
                                            .font(FirstWordFont.serif(12.5, italic: true))
                                            .foregroundStyle(FirstWordColors.textSecondary)
                                    }
                                    Text(entry.content)
                                        .font(FirstWordFont.sans(14))
                                        .foregroundStyle(FirstWordColors.textPrimary)
                                        .lineLimit(3)
                                }
                                .padding(.vertical, 6)
                            }
                            .listRowBackground(FirstWordColors.surface)
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task {
                                        try? await UserDatabase.shared.deleteJournalEntry(id: entry.id)
                                        await appState.reloadAll()
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .overlay(alignment: .bottomTrailing) {
                Button {
                    editingEntry = nil
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .frame(width: 56, height: 56)
                        .background(FirstWordColors.deepForestGreen, in: Circle())
                        .shadow(color: FirstWordColors.deepForestDark.opacity(0.25), radius: 8, y: 4)
                }
                .padding(20)
                .accessibilityLabel("New journal entry")
            }
            .sheet(isPresented: $showingEditor) {
                JournalEntryEditorSheet(
                    existing: editingEntry,
                    todayDayNumber: appState.dashboard?.activeReadingDay?.dayNumber,
                    todayRef: appState.dashboard?.activeReadingDay?.summaryTitle ?? ""
                )
            }
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .plainText,
                defaultFilename: "first-word-journal.md"
            ) { _ in }
        }
    }
}

private struct JournalEntryEditorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let existing: JournalEntryRecord?
    let todayDayNumber: Int?
    let todayRef: String

    @State private var title: String = ""
    @State private var selectedPrompt: String = BackupManager.guidedJournalPrompts.first ?? ""
    @State private var referenceLabel: String = ""
    @State private var content: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Guided Reflection Prompt") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(BackupManager.guidedJournalPrompts, id: \.self) { prompt in
                                Button(prompt) {
                                    selectedPrompt = prompt
                                }
                                .font(FirstWordFont.sans(12, weight: .semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .foregroundStyle(selectedPrompt == prompt ? FirstWordColors.warmIvory : FirstWordColors.textPrimary)
                                .background(
                                    selectedPrompt == prompt ? FirstWordColors.deepForestGreen : FirstWordColors.surfaceElevated,
                                    in: Capsule()
                                )
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Entry Details") {
                    TextField("Title", text: $title)
                    TextField("Scripture Reference (e.g. Matt. 5:1–20)", text: $referenceLabel)
                }

                Section("Reflection") {
                    TextEditor(text: $content)
                        .frame(minHeight: 180)
                        .font(FirstWordFont.serif(16))
                }
            }
            .navigationTitle(existing == nil ? "New Reflection" : "Edit Reflection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            try? await UserDatabase.shared.saveJournalEntry(
                                id: existing?.id,
                                title: title,
                                promptUsed: selectedPrompt,
                                content: content,
                                readingDayNumber: existing?.readingDayNumber ?? todayDayNumber,
                                referenceLabel: referenceLabel
                            )
                            await appState.reloadAll()
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                    .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    title = existing.title
                    selectedPrompt = existing.promptUsed
                    referenceLabel = existing.referenceLabel
                    content = existing.content
                } else {
                    referenceLabel = todayRef
                }
            }
        }
    }
}
