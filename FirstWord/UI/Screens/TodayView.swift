import SwiftUI

public struct TodayView: View {
    @Environment(AppState.self) private var appState
    @State private var showTranslationManager = false
    @State private var showLockScreenWizard = false
    @State private var showCertificate = false

    private let monthNames = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
                              "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    masthead

                    if let dash = appState.dashboard, let assignment = dash.activeReadingDay {
                        heroCard(dash: dash, assignment: assignment)

                        if dash.isBibleCompleted {
                            completedAnnualBanner
                        }

                        if !dash.missedDays.isEmpty {
                            catchUpEncouragementCard(missedCount: dash.missedDays.count)
                        }

                        pairedPortionsSection(assignment: assignment)

                        if !appState.todayLeadExcerpt.isEmpty {
                            leadVersePreviewCard(assignment: assignment)
                        }

                        annualSummaryFooter(dash: dash)
                    } else {
                        ProgressView("Preparing your daily reading...")
                            .frame(maxWidth: .infinity, minHeight: 220)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .sheet(isPresented: $showTranslationManager) {
                TranslationManagerView()
            }
            .sheet(isPresented: $showLockScreenWizard) {
                LockScreenSetupView()
            }
            .sheet(isPresented: $showCertificate) {
                CompletionCertificateView()
            }
        }
    }

    private var masthead: some View {
        HStack {
            FirstWordWordmark()
            Spacer()
            HStack(spacing: 8) {
                if let streak = appState.dashboard?.currentStreakDays, streak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption.bold())
                            .foregroundStyle(FirstWordColors.secondary)
                        Text("\(streak)d")
                            .font(FirstWordFont.sans(12, weight: .bold))
                            .foregroundStyle(FirstWordColors.primary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(FirstWordColors.primaryContainer, in: Capsule())
                }

                Button {
                    showTranslationManager = true
                } label: {
                    Text(appState.preferences.preferredTranslationId)
                        .font(FirstWordFont.sans(12, weight: .bold))
                        .foregroundStyle(FirstWordColors.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(FirstWordColors.surface, in: Capsule())
                        .overlay(Capsule().strokeBorder(FirstWordColors.outline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func heroCard(dash: JourneyDashboardState, assignment: DailyAssignmentState) -> some View {
        let doneCount = assignment.passages.filter { $0.status == .completed }.count
        let totalCount = max(1, assignment.passages.count)
        let dailyFraction = Double(doneCount) / Double(totalCount)
        let mIdx = min(max(0, assignment.monthNumber - 1), 11)
        let zone = appState.preferences.selectedTimeZoneId
        let todayDate = SimpleCalendarDate.today(timeZoneIdentifier: zone)

        return HeroSanctuaryCard {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(todayDate.formatted("EEEE, MMM d", timeZoneIdentifier: zone).uppercased())
                        .font(FirstWordFont.sans(11.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(FirstWordColors.softGoldBright)

                    Text(greetingText())
                        .font(FirstWordFont.serif(28, weight: .semibold))
                        .foregroundStyle(FirstWordColors.warmIvory)

                    Text(String(format: "DAY %03d / 365  •  %@ %d", assignment.dayNumber, monthNames[mIdx], assignment.dayOfMonth))
                        .font(FirstWordFont.sans(10.5, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(FirstWordColors.warmIvory.opacity(0.14), in: Capsule())
                }

                Spacer()

                CircularProgressRing(progress: dailyFraction, size: 68, lineWidth: 6) {
                    VStack(spacing: 0) {
                        Text("\(doneCount)/\(totalCount)")
                            .font(FirstWordFont.sans(15, weight: .bold))
                            .foregroundStyle(FirstWordColors.warmIvory)
                        Text("DONE")
                            .font(FirstWordFont.sans(8.5, weight: .bold))
                            .foregroundStyle(FirstWordColors.softGoldBright)
                    }
                }
            }

            Spacer().frame(height: 16)

            Text(assignment.summaryTitle)
                .font(FirstWordFont.serif(21, weight: .semibold))
                .foregroundStyle(FirstWordColors.warmIvory)

            Spacer().frame(height: 4)

            Text("Estimated \(assignment.estimatedMinutes) min  •  \(assignment.encouragementNote)")
                .font(FirstWordFont.sans(12.5))
                .foregroundStyle(FirstWordColors.warmIvory.opacity(0.82))

            Spacer().frame(height: 16)

            let nextPassage = assignment.passages.first(where: { $0.status != .completed }) ?? assignment.passages.first
            if let nextPassage {
                Button {
                    appState.activeReadingRoute = ReadingRoute.fromPassage(nextPassage)
                } label: {
                    HStack {
                        Image(systemName: doneCount == totalCount ? "checkmark.circle.fill" : "book.pages.fill")
                        Text(doneCount == totalCount ? "Review Today's Scripture" : "Begin Reading \(nextPassage.displayTitle)")
                            .font(FirstWordFont.sans(14.5, weight: .bold))
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .foregroundStyle(FirstWordColors.deepForestGreen)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(FirstWordColors.warmIvory, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func pairedPortionsSection(assignment: DailyAssignmentState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TODAY'S STUDY GUIDE PORTIONS")
                    .font(FirstWordFont.sans(11.5, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(FirstWordColors.textSecondary)
                Spacer()
                Button("Full 12-Month Plan") {
                    appState.selectedTab = .journey
                }
                .font(FirstWordFont.sans(12, weight: .semibold))
                .foregroundStyle(FirstWordColors.primary)
            }

            ForEach(assignment.passages) { passage in
                let isDone = passage.status == .completed
                EditorialCard(
                    background: isDone ? FirstWordColors.primaryContainer.opacity(0.45) : FirstWordColors.surface,
                    borderColor: isDone ? FirstWordColors.completedGreen.opacity(0.45) : FirstWordColors.outline
                ) {
                    HStack(spacing: 14) {
                        StudyGuideCheckbox(isChecked: isDone) {
                            Task {
                                await appState.togglePassageCompletion(
                                    dayNumber: passage.dayNumber,
                                    sectionIndex: passage.sectionIndex
                                )
                            }
                        }

                        Button {
                            appState.activeReadingRoute = ReadingRoute.fromPassage(passage)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        SectionBadge(section: passage.section)
                                        Text(passage.section.fullLabel.uppercased())
                                            .font(FirstWordFont.sans(10.5, weight: .bold))
                                            .foregroundStyle(FirstWordColors.textSecondary)
                                    }
                                    Text(passage.displayTitle)
                                        .font(FirstWordFont.serif(19, weight: .semibold))
                                        .foregroundStyle(isDone ? FirstWordColors.textSecondary : FirstWordColors.textPrimary)
                                        .strikethrough(isDone, color: FirstWordColors.textSecondary)
                                    Text("~\(passage.estimatedMinutes) min read")
                                        .font(FirstWordFont.sans(12))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                }
                                Spacer()
                                ReadingStatusPill(status: passage.status)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func leadVersePreviewCard(assignment: DailyAssignmentState) -> some View {
        EditorialCard(background: FirstWordColors.surfaceElevated) {
            VStack(alignment: .leading, spacing: 8) {
                Text("MORNING WORD EXCERPT")
                    .font(FirstWordFont.sans(10.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(FirstWordColors.secondary)
                Text("“\(appState.todayLeadExcerpt)”")
                    .font(FirstWordFont.serif(16.5, weight: .regular, italic: true))
                    .foregroundStyle(FirstWordColors.textPrimary)
                    .lineSpacing(5)
                HStack {
                    Text("\(assignment.passages.first?.displayTitle ?? "") • \(appState.preferences.preferredTranslationId)")
                        .font(FirstWordFont.sans(12, weight: .semibold))
                        .foregroundStyle(FirstWordColors.textSecondary)
                    Spacer()
                    Button("Lock Screen Setup") {
                        showLockScreenWizard = true
                    }
                    .font(FirstWordFont.sans(12, weight: .bold))
                    .foregroundStyle(FirstWordColors.primary)
                }
            }
        }
    }

    private func catchUpEncouragementCard(missedCount: Int) -> some View {
        EditorialCard(background: FirstWordColors.otBg.opacity(0.65), borderColor: FirstWordColors.secondary.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "leaf.fill")
                        .foregroundStyle(FirstWordColors.secondary)
                    Text("Grace for today. Strength for tomorrow.")
                        .font(FirstWordFont.sans(13.5, weight: .bold))
                        .foregroundStyle(FirstWordColors.textPrimary)
                }
                Text("You have \(missedCount) earlier day\(missedCount == 1 ? "" : "s") with unfinished portions. Pick up gently right where you are or open My Journey to redistribute.")
                    .font(FirstWordFont.sans(12.5))
                    .foregroundStyle(FirstWordColors.textSecondary)
                HStack(spacing: 12) {
                    if let firstMissed = appState.dashboard?.missedDays.first?.passages.first(where: { $0.status != .completed }) {
                        Button("Resume \(firstMissed.displayTitle)") {
                            appState.activeReadingRoute = ReadingRoute.fromPassage(firstMissed)
                        }
                        .font(FirstWordFont.sans(12.5, weight: .bold))
                        .foregroundStyle(FirstWordColors.primary)
                    }
                    Button("Catch-Up Options") {
                        appState.selectedTab = .journey
                    }
                    .font(FirstWordFont.sans(12.5, weight: .semibold))
                    .foregroundStyle(FirstWordColors.secondary)
                }
            }
        }
    }

    private var completedAnnualBanner: some View {
        EditorialCard(background: FirstWordColors.primaryContainer, borderColor: FirstWordColors.completedGreen) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ALL 365 DAYS COMPLETED")
                        .font(FirstWordFont.sans(11, weight: .bold))
                        .foregroundStyle(FirstWordColors.completedGreen)
                    Text("Your Year in God's Word is complete!")
                        .font(FirstWordFont.serif(18, weight: .semibold))
                    Button("Open Completion Certificate") {
                        showCertificate = true
                    }
                    .font(FirstWordFont.sans(13, weight: .bold))
                    .foregroundStyle(FirstWordColors.primary)
                }
                Spacer()
                Image(systemName: "rosette")
                    .font(.largeTitle)
                    .foregroundStyle(FirstWordColors.secondary)
            }
        }
    }

    private func annualSummaryFooter(dash: JourneyDashboardState) -> some View {
        EditorialCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("ANNUAL STUDY PROGRESS")
                        .font(FirstWordFont.sans(11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.textSecondary)
                    Spacer()
                    Text(String(format: "%.2f%%", dash.annualCompletionPercent))
                        .font(FirstWordFont.sans(13, weight: .bold))
                        .foregroundStyle(FirstWordColors.primary)
                }

                ProgressView(value: min(max(dash.annualCompletionPercent / 100.0, 0), 1))
                    .tint(FirstWordColors.completedGreen)

                HStack(spacing: 12) {
                    Label("\(dash.ntCompletedCount)/\(dash.ntTotalCount) NT", systemImage: "bookmark.fill")
                    Label("\(dash.otCompletedCount)/\(dash.otTotalCount) OT", systemImage: "scroll.fill")
                    Spacer()
                    Button("Journal") {
                        appState.selectedTab = .journal
                    }
                    .font(FirstWordFont.sans(12.5, weight: .bold))
                    .foregroundStyle(FirstWordColors.primary)
                }
                .font(FirstWordFont.sans(12, weight: .semibold))
                .foregroundStyle(FirstWordColors.textSecondary)
            }
        }
    }

    private func greetingText() -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: appState.preferences.selectedTimeZoneId) ?? TimeZone.current
        let hour = cal.component(.hour, from: Date())
        switch hour {
        case 4..<12: return "Good Morning."
        case 12..<17: return "Good Afternoon."
        default: return "Good Evening."
        }
    }
}
