import SwiftUI

public enum JourneyViewMode: String, CaseIterable {
    case monthlyChecklist = "Monthly Checklist"
    case annualOverview = "365 Overview"
}

public struct JourneyView: View {
    @Environment(AppState.self) private var appState

    @State private var viewMode: JourneyViewMode = .monthlyChecklist
    @State private var selectedMonthNumber: Int = Calendar.current.component(.month, from: Date())
    @State private var selectedPreviewDay: DailyAssignmentState?
    @State private var catchUpMessage: String?
    @State private var showCertificate = false

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ONE YEAR READING PLAN")
                                .font(FirstWordFont.serif(22, weight: .semibold))
                                .foregroundStyle(FirstWordColors.textPrimary)
                            Text(appState.dashboard?.plan?.name ?? "Paired NT & OT Study Guide")
                                .font(FirstWordFont.sans(12))
                                .foregroundStyle(FirstWordColors.textSecondary)
                        }
                        Spacer()
                        if let pct = appState.dashboard?.annualCompletionPercent {
                            Text(String(format: "%.1f%%", pct))
                                .font(FirstWordFont.sans(13.5, weight: .bold))
                                .foregroundStyle(FirstWordColors.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(FirstWordColors.primaryContainer, in: Capsule())
                        }
                    }

                    Picker("Mode", selection: $viewMode) {
                        ForEach(JourneyViewMode.allCases, id: \.self) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)

                if let dash = appState.dashboard {
                    switch viewMode {
                    case .monthlyChecklist:
                        monthlyChecklistView(dash: dash)
                    case .annualOverview:
                        annualOverviewView(dash: dash)
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .sheet(item: $selectedPreviewDay) { day in
                dayPreviewSheet(day)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showCertificate) {
                CompletionCertificateView()
            }
        }
    }

    private func monthlyChecklistView(dash: JourneyDashboardState) -> some View {
        let monthSummary = dash.studyMonths.first(where: { $0.monthNumber == selectedMonthNumber }) ?? dash.studyMonths.first

        return VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(dash.studyMonths) { month in
                        let isSelected = month.monthNumber == (monthSummary?.monthNumber ?? 1)
                        Button {
                            selectedMonthNumber = month.monthNumber
                        } label: {
                            HStack(spacing: 6) {
                                Text(month.shortName.uppercased())
                                    .font(FirstWordFont.sans(12, weight: .bold))
                                Text("\(month.completedPortions)/\(month.totalPortions)")
                                    .font(FirstWordFont.sans(11))
                                    .opacity(0.85)
                            }
                            .foregroundStyle(isSelected ? FirstWordColors.warmIvory : FirstWordColors.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                isSelected ? FirstWordColors.deepForestGreen : FirstWordColors.surface,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().strokeBorder(isSelected ? FirstWordColors.deepForestGreen : FirstWordColors.outline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 6)
            }

            if let monthSummary {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        // Month Header Banner
                        HeroSanctuaryCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(monthSummary.monthName.uppercased()) CHECKLIST")
                                        .font(FirstWordFont.sans(11.5, weight: .bold))
                                        .tracking(1.1)
                                        .foregroundStyle(FirstWordColors.softGoldBright)
                                    Text("\(monthSummary.completedPortions) of \(monthSummary.totalPortions) portions read")
                                        .font(FirstWordFont.serif(20, weight: .semibold))
                                        .foregroundStyle(FirstWordColors.warmIvory)
                                    Text("\(monthSummary.completedDays) full days completed")
                                        .font(FirstWordFont.sans(12))
                                        .foregroundStyle(FirstWordColors.warmIvory.opacity(0.8))
                                }
                                Spacer()
                                CircularProgressRing(progress: monthSummary.fraction, size: 58, lineWidth: 5) {
                                    Text("\(Int((monthSummary.fraction * 100).rounded()))%")
                                        .font(FirstWordFont.sans(12.5, weight: .bold))
                                        .foregroundStyle(FirstWordColors.warmIvory)
                                }
                            }
                        }

                        // Column Header matching Study Guide sheet
                        HStack {
                            Text("DAY").frame(width: 44, alignment: .leading)
                            Text("NEW TESTAMENT").frame(maxWidth: .infinity, alignment: .leading)
                            Text("OLD TESTAMENT").frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(FirstWordFont.sans(10.5, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.top, 4)

                        ForEach(monthSummary.days) { day in
                            studyGuideDayRow(day: day, isToday: day.dayNumber == dash.currentCalendarDay)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private func studyGuideDayRow(day: DailyAssignmentState, isToday: Bool) -> some View {
        let nt = day.passages.first(where: { $0.section == .nt }) ?? day.passages.first
        let ot = day.passages.first(where: { $0.section == .ot }) ?? (day.passages.count > 1 ? day.passages[1] : nil)

        return HStack(spacing: 10) {
            VStack(spacing: 2) {
                Text("\(day.dayOfMonth)")
                    .font(FirstWordFont.sans(14, weight: .bold))
                    .foregroundStyle(isToday ? FirstWordColors.warmIvory : FirstWordColors.textPrimary)
                Text(String(format: "D%03d", day.dayNumber))
                    .font(FirstWordFont.sans(9.5, weight: .semibold))
                    .foregroundStyle(isToday ? FirstWordColors.softGoldBright : FirstWordColors.textSecondary)
            }
            .frame(width: 42, height: 48)
            .background(
                isToday ? FirstWordColors.deepForestGreen : FirstWordColors.surfaceElevated,
                in: RoundedRectangle(cornerRadius: 10)
            )

            if let nt {
                portionCell(passage: nt)
            }
            if let ot {
                portionCell(passage: ot)
            }
        }
        .padding(10)
        .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isToday ? FirstWordColors.secondary : FirstWordColors.outline, lineWidth: isToday ? 1.5 : 1)
        )
    }

    private func portionCell(passage: PassageAssignmentState) -> some View {
        let done = passage.status == .completed
        return HStack(spacing: 8) {
            StudyGuideCheckbox(isChecked: done) {
                Task {
                    await appState.togglePassageCompletion(dayNumber: passage.dayNumber, sectionIndex: passage.sectionIndex)
                }
            }
            Button {
                appState.activeReadingRoute = ReadingRoute.fromPassage(passage)
            } label: {
                VStack(alignment: .leading, spacing: 1) {
                    Text(passage.displayTitle)
                        .font(FirstWordFont.serif(13.5, weight: .semibold))
                        .foregroundStyle(done ? FirstWordColors.textSecondary : FirstWordColors.textPrimary)
                        .strikethrough(done)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("~\(passage.estimatedMinutes)m")
                        .font(FirstWordFont.sans(10))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func annualOverviewView(dash: JourneyDashboardState) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HeroSanctuaryCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ANNUAL COMPLETION")
                                .font(FirstWordFont.sans(11, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FirstWordColors.softGoldBright)
                            Text(String(format: "%.1f%% Completed", dash.annualCompletionPercent))
                                .font(FirstWordFont.serif(25, weight: .semibold))
                                .foregroundStyle(FirstWordColors.warmIvory)
                            Text("\(dash.completedChaptersCount) of 1,189 chapters  •  \(dash.completedBooksCount) / 66 books")
                                .font(FirstWordFont.sans(12.5))
                                .foregroundStyle(FirstWordColors.warmIvory.opacity(0.84))
                        }
                        Spacer()
                        CircularProgressRing(progress: dash.annualCompletionPercent / 100.0, size: 68, lineWidth: 6) {
                            Text("\(dash.currentStreakDays)d")
                                .font(FirstWordFont.sans(14, weight: .bold))
                                .foregroundStyle(FirstWordColors.warmIvory)
                        }
                    }

                    if dash.isBibleCompleted {
                        Spacer().frame(height: 12)
                        Button("View Completion Certificate") {
                            showCertificate = true
                        }
                        .font(FirstWordFont.sans(13.5, weight: .bold))
                        .foregroundStyle(FirstWordColors.deepForestGreen)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(FirstWordColors.warmIvory, in: Capsule())
                    }
                }

                // Never Miss the Word System
                EditorialCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("NEVER MISS THE WORD")
                            .font(FirstWordFont.sans(11, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(FirstWordColors.secondary)
                        Text(dash.missedDays.isEmpty
                            ? "You are completely caught up on your reading schedule."
                            : "One chapter at a time. You have \(dash.missedDays.count) earlier day\(dash.missedDays.count == 1 ? "" : "s") still open.")
                            .font(FirstWordFont.sans(13))
                            .foregroundStyle(FirstWordColors.textSecondary)

                        Picker(
                            "Pacing",
                            selection: Binding(
                                get: { dash.plan?.catchUpMode ?? .standard },
                                set: { mode in Task { await appState.setCatchUpMode(mode) } }
                            )
                        ) {
                            ForEach(CatchUpMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        if !dash.missedDays.isEmpty {
                            Button("Gently Redistribute Remaining Chapters") {
                                Task {
                                    catchUpMessage = await appState.redistributeMissedNow()
                                }
                            }
                            .font(FirstWordFont.sans(13, weight: .bold))
                            .foregroundStyle(FirstWordColors.primary)
                            .padding(.top, 4)
                        }

                        if let catchUpMessage {
                            Text(catchUpMessage)
                                .font(FirstWordFont.sans(12))
                                .foregroundStyle(FirstWordColors.completedGreen)
                        }
                    }
                }

                // Milestones
                EditorialCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("MILESTONES")
                            .font(FirstWordFont.sans(11, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(FirstWordColors.textSecondary)
                        ForEach(dash.milestones) { m in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(m.title)
                                        .font(FirstWordFont.sans(14, weight: .semibold))
                                    Spacer()
                                    Text("\(m.completedChapters)/\(m.totalChapters)")
                                        .font(FirstWordFont.sans(12, weight: .bold))
                                        .foregroundStyle(FirstWordColors.primary)
                                }
                                ProgressView(value: m.fraction)
                                    .tint(m.isCompleted ? FirstWordColors.completedGreen : FirstWordColors.secondary)
                            }
                        }
                    }
                }

                // 365 Visual Calendar Grid
                EditorialCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("365-DAY READING CALENDAR")
                            .font(FirstWordFont.sans(11, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(FirstWordColors.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 15), spacing: 4) {
                            ForEach(dash.assignments) { day in
                                let dotColor: Color = switch day.dayStatus {
                                case .completed: FirstWordColors.completedGreen
                                case .inProgress: FirstWordColors.inProgressGold
                                case .notStarted:
                                    day.dayNumber == dash.currentCalendarDay
                                        ? FirstWordColors.deepForestGreen
                                        : FirstWordColors.outline.opacity(0.6)
                                }
                                Button {
                                    selectedPreviewDay = day
                                } label: {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(dotColor)
                                        .frame(height: 16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .strokeBorder(
                                                    day.dayNumber == dash.currentCalendarDay ? FirstWordColors.secondary : .clear,
                                                    lineWidth: 1.5
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
    }

    private func dayPreviewSheet(_ day: DailyAssignmentState) -> some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(String(format: "DAY %03d • %@", day.dayNumber, day.scheduledDate.formatted("MMM d, yyyy")))
                        .font(FirstWordFont.sans(12, weight: .bold))
                        .foregroundStyle(FirstWordColors.secondary)
                    Spacer()
                    ReadingStatusPill(status: day.dayStatus)
                }
                Text(day.summaryTitle)
                    .font(FirstWordFont.serif(21, weight: .semibold))
                Text("~\(day.estimatedMinutes) min • \(day.encouragementNote)")
                    .font(FirstWordFont.sans(13))
                    .foregroundStyle(FirstWordColors.textSecondary)

                ForEach(day.passages) { p in
                    HStack(spacing: 12) {
                        StudyGuideCheckbox(isChecked: p.status == .completed) {
                            Task {
                                await appState.togglePassageCompletion(dayNumber: p.dayNumber, sectionIndex: p.sectionIndex)
                                selectedPreviewDay = appState.dashboard?.assignments.first(where: { $0.dayNumber == day.dayNumber })
                            }
                        }
                        SectionBadge(section: p.section)
                        Text(p.displayTitle)
                            .font(FirstWordFont.serif(16.5, weight: .semibold))
                        Spacer()
                        Button("Open") {
                            selectedPreviewDay = nil
                            appState.activeReadingRoute = ReadingRoute.fromPassage(p)
                        }
                        .font(FirstWordFont.sans(13, weight: .bold))
                        .foregroundStyle(FirstWordColors.primary)
                    }
                    .padding(12)
                    .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                Spacer()
            }
            .padding(20)
            .background(FirstWordColors.background)
        }
    }
}

public struct CompletionCertificateView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                HeroSanctuaryCard {
                    VStack(spacing: 16) {
                        DawnBibleMark(primaryTint: FirstWordColors.warmIvory, goldTint: FirstWordColors.softGoldBright, size: 42)
                        Text("CERTIFICATE OF COMPLETION")
                            .font(FirstWordFont.sans(11.5, weight: .bold))
                            .tracking(2.0)
                            .foregroundStyle(FirstWordColors.softGoldBright)
                        Text("Read the Whole Bible in One Year")
                            .font(FirstWordFont.serif(26, weight: .semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(FirstWordColors.warmIvory)
                        Text("66 Canonical Books • 1,189 Chapters • 365 Faithful Days")
                            .font(FirstWordFont.sans(13, weight: .medium))
                            .foregroundStyle(FirstWordColors.warmIvory.opacity(0.84))
                        Divider().overlay(FirstWordColors.softGoldBright.opacity(0.4))
                        Text("“Your word is a lamp to my feet and a light to my path.” — Psalm 119:105")
                            .font(FirstWordFont.serif(14, italic: true))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(FirstWordColors.warmIvory.opacity(0.9))
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)

                ShareLink(item: "I completed reading the entire Bible in 365 days with FIRST WORD!") {
                    Label("Share Milestone", systemImage: "square.and.arrow.up")
                        .font(FirstWordFont.sans(15, weight: .bold))
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 13)
                        .background(FirstWordColors.deepForestGreen, in: Capsule())
                }
                Spacer()
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
