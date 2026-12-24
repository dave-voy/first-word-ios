import SwiftUI
import UniformTypeIdentifiers

public struct BackupJSONDocument: FileDocument {
    public static var readableContentTypes: [UTType] { [.json] }
    public var data: Data

    public init(data: Data) {
        self.data = data
    }

    public init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

public struct SettingsView: View {
    @Environment(AppState.self) private var appState

    @State private var showLockScreenSetup = false
    @State private var showWallpaperStudio = false
    @State private var showTranslationManager = false
    @State private var showPlanResetAlert = false
    @State private var showBackupExporter = false
    @State private var showBackupImporter = false
    @State private var backupDocument = BackupJSONDocument(data: Data())
    @State private var statusBanner: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                if let statusBanner {
                    Section {
                        Text(statusBanner)
                            .font(FirstWordFont.sans(13.5, weight: .semibold))
                            .foregroundStyle(FirstWordColors.completedGreen)
                    }
                }

                Section("Lock Screen & Daily Automation") {
                    Button {
                        showLockScreenSetup = true
                    } label: {
                        LabeledContent("Lock-Screen & Notification Setup") {
                            Text(appState.notificationStatus.isGranted ? "Enabled" : "Configure")
                                .foregroundStyle(FirstWordColors.secondary)
                        }
                    }

                    Button {
                        showWallpaperStudio = true
                    } label: {
                        LabeledContent("Scripture Wallpaper Studio") {
                            Text(appState.wallpaperPrefs.template.displayName)
                                .foregroundStyle(FirstWordColors.secondary)
                        }
                    }
                }

                Section("Bible & Annual Plan") {
                    Button {
                        showTranslationManager = true
                    } label: {
                        LabeledContent("Preferred Translation") {
                            Text(appState.preferences.preferredTranslationId)
                                .foregroundStyle(FirstWordColors.secondary)
                        }
                    }

                    Picker(
                        "Reading Plan",
                        selection: Binding(
                            get: { appState.dashboard?.plan?.planType ?? .oneYearStudyGuide },
                            set: { newPlan in
                                Task {
                                    let today = SimpleCalendarDate.today(timeZoneIdentifier: appState.preferences.selectedTimeZoneId)
                                    try? await UserDatabase.shared.createNewPlan(
                                        planType: newPlan,
                                        startDate: appState.dashboard?.plan?.startDate ?? today,
                                        preserveExistingProgress: true
                                    )
                                    await appState.reloadAll()
                                    await DailyNotificationManager.rescheduleUpcomingNotifications()
                                }
                            }
                        )
                    ) {
                        ForEach(ReadingPlanType.allCases) { p in
                            Text(p.displayName).tag(p)
                        }
                    }

                    Picker(
                        "Catch-Up Approach",
                        selection: Binding(
                            get: { appState.dashboard?.plan?.catchUpMode ?? .standard },
                            set: { mode in Task { await appState.setCatchUpMode(mode) } }
                        )
                    ) {
                        ForEach(CatchUpMode.allCases) { m in
                            Text(m.displayName).tag(m)
                        }
                    }

                    Button("Start Fresh 365-Day Journey Today", role: .destructive) {
                        showPlanResetAlert = true
                    }
                }

                Section("Typography & Display") {
                    Picker(
                        "Appearance",
                        selection: Binding(
                            get: { appState.preferences.themeMode },
                            set: { mode in Task { await appState.updatePreferences { $0.themeMode = mode } } }
                        )
                    ) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }

                    Toggle(
                        "Use Lora Serif for Scripture",
                        isOn: Binding(
                            get: { appState.preferences.readerUseSerif },
                            set: { val in Task { await appState.updatePreferences { $0.readerUseSerif = val } } }
                        )
                    )

                    VStack(alignment: .leading) {
                        Text("Font Size: \(Int(appState.preferences.readerFontSizePt)) pt")
                        Slider(
                            value: Binding(
                                get: { appState.preferences.readerFontSizePt },
                                set: { val in Task { await appState.updatePreferences { $0.readerFontSizePt = val } } }
                            ),
                            in: 15...30,
                            step: 1
                        )
                    }
                }

                Section("Local Backup & Privacy") {
                    Button("Export Backup JSON (Android & iOS v2)") {
                        Task {
                            if let data = try? await BackupManager.exportBackupData() {
                                backupDocument = BackupJSONDocument(data: data)
                                showBackupExporter = true
                            }
                        }
                    }

                    Button("Restore from Backup JSON") {
                        showBackupImporter = true
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Zero Accounts • Zero Tracking • Offline First")
                            .font(FirstWordFont.sans(13, weight: .bold))
                        Text("Your reading progress, highlights, bookmarks, and spiritual journal never leave this iPhone unless you explicitly export them.")
                            .font(FirstWordFont.sans(12))
                            .foregroundStyle(FirstWordColors.textSecondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showLockScreenSetup) { LockScreenSetupView() }
            .sheet(isPresented: $showWallpaperStudio) { WallpaperStudioView() }
            .sheet(isPresented: $showTranslationManager) { TranslationManagerView() }
            .alert("Begin Fresh 365-Day Journey?", isPresented: $showPlanResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Start Day 1 Today", role: .destructive) {
                    Task {
                        let today = SimpleCalendarDate.today(timeZoneIdentifier: appState.preferences.selectedTimeZoneId)
                        let currentType = appState.dashboard?.plan?.planType ?? .oneYearStudyGuide
                        try? await UserDatabase.shared.createNewPlan(planType: currentType, startDate: today)
                        await appState.reloadAll()
                        await DailyNotificationManager.rescheduleUpcomingNotifications()
                        statusBanner = "Started a fresh 365-day journey beginning today."
                    }
                }
            } message: {
                Text("Resets daily assignments so Day 1 matches today.")
            }
            .fileExporter(
                isPresented: $showBackupExporter,
                document: backupDocument,
                contentType: .json,
                defaultFilename: "first-word-backup.json"
            ) { result in
                if case .success = result {
                    statusBanner = "Backup JSON exported cleanly."
                }
            }
            .fileImporter(
                isPresented: $showBackupImporter,
                allowedContentTypes: [.json]
            ) { result in
                if case .success(let url) = result {
                    Task {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        if let data = try? Data(contentsOf: url) {
                            try? await BackupManager.restoreBackupData(data)
                            await appState.reloadAll()
                            statusBanner = "Backup restored cleanly."
                        }
                    }
                }
            }
        }
    }
}

public struct LockScreenSetupView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var reminderTime = Date()
    @State private var showVersePreview = true

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                Section("1. Notification Permission (Honest OS Check)") {
                    LabeledContent("Permission Status") {
                        Text(appState.notificationStatus.isGranted ? "Granted" : "Not Granted")
                            .foregroundStyle(appState.notificationStatus.isGranted ? FirstWordColors.completedGreen : FirstWordColors.errorCrimson)
                    }
                    LabeledContent("Show on Lock Screen") {
                        Text(appState.notificationStatus.lockScreenEnabled ? "Enabled" : "Restricted in Settings")
                    }
                    LabeledContent("Scheduled Upcoming Days") {
                        Text("\(appState.notificationStatus.scheduledCount) days")
                    }

                    if !appState.notificationStatus.isGranted {
                        Button("Grant Daily Reminder Permission") {
                            Task {
                                _ = await DailyNotificationManager.requestPermission()
                                await DailyNotificationManager.rescheduleUpcomingNotifications()
                                await appState.reloadAll()
                            }
                        }
                    }

                    DatePicker("Daily Morning Reminder", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    Toggle("Include Lead Scripture Verse Preview", isOn: $showVersePreview)

                    Button("Save Reminder Schedule") {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
                        var updated = appState.reminder
                        updated.isEnabled = true
                        updated.hour = comps.hour ?? 6
                        updated.minute = comps.minute ?? 30
                        updated.showVersePreview = showVersePreview
                        updated.timeZoneId = TimeZone.current.identifier
                        Task { await appState.saveReminder(updated) }
                    }
                }

                Section("2. iPhone Lock Screen Widget (WidgetKit)") {
                    Text("1. Touch and hold your iPhone Lock Screen and tap Customize.\n2. Tap the widget tray below the clock.\n3. Add FIRST WORD (NT + OT Daily Reference or Portion Ring) so Scripture appears automatically every morning.")
                        .font(FirstWordFont.sans(13))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }

                Section("3. Optional Daily Lock-Screen Wallpaper (Apple Shortcuts)") {
                    Text("iOS prevents apps from swapping your Lock Screen wallpaper directly, so FIRST WORD exposes a built-in Shortcuts action (“Generate Today's Scripture Wallpaper”). Pair it with a Personal Automation -> Time of Day -> Set Wallpaper Photo to refresh every dawn automatically.")
                        .font(FirstWordFont.sans(13))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
            }
            .navigationTitle("Lock-Screen Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                c.hour = appState.reminder.hour
                c.minute = appState.reminder.minute
                reminderTime = Calendar.current.date(from: c) ?? Date()
                showVersePreview = appState.reminder.showVersePreview
            }
        }
    }
}

public struct WallpaperStudioView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var localPrefs = WallpaperPreferencesState()
    @State private var previewImage: UIImage?
    @State private var statusMessage: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let previewImage {
                        Image(uiImage: previewImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 320)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .shadow(radius: 10)
                    }

                    EditorialCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("TEMPLATE THEME")
                                .font(FirstWordFont.sans(11, weight: .bold))
                                .foregroundStyle(FirstWordColors.secondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(WallpaperTemplate.allCases) { tpl in
                                        Button(tpl.displayName) {
                                            localPrefs.template = tpl
                                            refreshPreview()
                                        }
                                        .font(FirstWordFont.sans(12.5, weight: .semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .foregroundStyle(localPrefs.template == tpl ? FirstWordColors.warmIvory : FirstWordColors.textPrimary)
                                        .background(
                                            localPrefs.template == tpl ? FirstWordColors.deepForestGreen : FirstWordColors.surfaceElevated,
                                            in: Capsule()
                                        )
                                    }
                                }
                            }

                            Picker("Font", selection: $localPrefs.fontStyle) {
                                ForEach(WallpaperFontStyle.allCases) { f in Text(f.label).tag(f) }
                            }
                            Picker("Alignment", selection: $localPrefs.textAlignment) {
                                ForEach(WallpaperTextAlign.allCases) { a in Text(a.label).tag(a) }
                            }
                            .pickerStyle(.segmented)

                            Toggle("Show Date", isOn: $localPrefs.showDate)
                            Toggle("Show FIRST WORD Branding", isOn: $localPrefs.showBranding)
                        }
                    }

                    HStack(spacing: 12) {
                        Button("Save to Photos") {
                            Task {
                                await appState.saveWallpaperPrefs(localPrefs)
                                if let previewImage {
                                    do {
                                        try await ScriptureWallpaperRenderer.saveImageToPhotosLibrary(previewImage)
                                        statusMessage = "Saved to Photos! Set it via Settings -> Wallpaper or automate daily in Apple Shortcuts."
                                    } catch {
                                        statusMessage = error.localizedDescription
                                    }
                                }
                            }
                        }
                        .font(FirstWordFont.sans(14.5, weight: .bold))
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(FirstWordColors.deepForestGreen, in: RoundedRectangle(cornerRadius: 14))
                    }

                    if let statusMessage {
                        Text(statusMessage)
                            .font(FirstWordFont.sans(12.5))
                            .foregroundStyle(FirstWordColors.primary)
                    }
                }
                .padding(18)
            }
            .background(FirstWordColors.background)
            .navigationTitle("Wallpaper Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        Task { await appState.saveWallpaperPrefs(localPrefs) }
                        dismiss()
                    }
                }
            }
            .onAppear {
                localPrefs = appState.wallpaperPrefs
                refreshPreview()
            }
            .onChange(of: localPrefs) { _, _ in
                refreshPreview()
            }
        }
    }

    private func refreshPreview() {
        let day = appState.dashboard?.activeReadingDay
        let input = WallpaperRenderInput(
            dayNumber: day?.dayNumber ?? 1,
            referenceTitle: day?.summaryTitle ?? "Matt. 1  •  Gen. 1–2",
            scriptureExcerpt: appState.todayLeadExcerpt,
            translationCode: appState.preferences.preferredTranslationId,
            date: day?.scheduledDate ?? SimpleCalendarDate.today(timeZoneIdentifier: appState.preferences.selectedTimeZoneId),
            prefs: localPrefs
        )
        previewImage = ScriptureWallpaperRenderer.render(input: input, size: CGSize(width: 590, height: 1278))
    }
}

public struct TranslationManagerView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var downloadable: [DownloadableTranslationCatalogEntry] = []
    @State private var downloadingId: String?
    @State private var statusMessage: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                if let statusMessage {
                    Section { Text(statusMessage).font(FirstWordFont.sans(13)) }
                }

                Section("Installed Offline Translations") {
                    ForEach(appState.translations) { t in
                        Button {
                            Task {
                                await appState.updatePreferences { $0.preferredTranslationId = t.id }
                                dismiss()
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(t.code) — \(t.name)")
                                        .font(FirstWordFont.sans(14.5, weight: .semibold))
                                        .foregroundStyle(FirstWordColors.textPrimary)
                                    Text("\(t.licenseName) • \(t.verseCount) verses")
                                        .font(FirstWordFont.sans(12))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                }
                                Spacer()
                                if appState.preferences.preferredTranslationId == t.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(FirstWordColors.completedGreen)
                                }
                            }
                        }
                    }
                }

                Section("Additional Public-Domain Packages") {
                    ForEach(downloadable) { item in
                        let alreadyInstalled = appState.translations.contains(where: { $0.id == item.id })
                        if !alreadyInstalled {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(item.code) — \(item.name)")
                                        .font(FirstWordFont.sans(14, weight: .semibold))
                                    Text(item.licenseName)
                                        .font(FirstWordFont.sans(11.5))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                }
                                Spacer()
                                if downloadingId == item.id {
                                    ProgressView()
                                } else {
                                    Button("Download") {
                                        Task {
                                            downloadingId = item.id
                                            do {
                                                try await TranslationDownloadService.downloadAndInstall(item)
                                                await appState.reloadAll()
                                                statusMessage = "\(item.code) installed offline."
                                            } catch {
                                                statusMessage = error.localizedDescription
                                            }
                                            downloadingId = nil
                                        }
                                    }
                                    .font(FirstWordFont.sans(13, weight: .bold))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Translations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                downloadable = TranslationDownloadService.loadDownloadableCatalog()
            }
        }
    }
}
