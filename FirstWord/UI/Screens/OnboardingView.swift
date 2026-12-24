import SwiftUI

public struct OnboardingView: View {
    @Environment(AppState.self) private var appState

    @State private var step = 0
    @State private var selectedTranslation = "BSB"
    @State private var selectedPlan: ReadingPlanType = .oneYearStudyGuide
    @State private var startFromJan1 = false
    @State private var enableNotifications = true
    @State private var reminderTime: Date = {
        var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        c.hour = 6
        c.minute = 30
        return Calendar.current.date(from: c) ?? Date()
    }()
    @State private var isSubmitting = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Progress Stepper Bar
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { idx in
                            Capsule()
                                .fill(idx <= step ? FirstWordColors.primary : FirstWordColors.outline)
                                .frame(height: 5)
                        }
                    }

                    if step == 0 {
                        welcomeStep
                    } else if step == 1 {
                        planAndTranslationStep
                    } else {
                        scheduleAndLockScreenStep
                    }
                }
                .padding(22)
            }
            .background(FirstWordColors.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    if step > 0 {
                        Button("Back") {
                            withAnimation { step -= 1 }
                        }
                        .font(FirstWordFont.sans(15, weight: .semibold))
                        .foregroundStyle(FirstWordColors.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(FirstWordColors.surface, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(FirstWordColors.outline, lineWidth: 1)
                        )
                    }

                    Button {
                        if step < 2 {
                            withAnimation { step += 1 }
                        } else {
                            finishSetup()
                        }
                    } label: {
                        HStack {
                            if isSubmitting {
                                ProgressView().tint(FirstWordColors.warmIvory)
                            }
                            Text(step < 2 ? "Continue" : "Begin Day 1")
                                .font(FirstWordFont.sans(15.5, weight: .bold))
                        }
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(FirstWordColors.deepForestGreen, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(isSubmitting)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(.ultraThinMaterial)
            }
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            HeroSanctuaryCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        DawnBibleMark(primaryTint: FirstWordColors.warmIvory, goldTint: FirstWordColors.softGoldBright, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("FIRST WORD")
                                .font(FirstWordFont.sans(14, weight: .bold))
                                .tracking(1.6)
                                .foregroundStyle(FirstWordColors.softGoldBright)
                            Text("BIBLE IN ONE YEAR")
                                .font(FirstWordFont.sans(10.5, weight: .semibold))
                                .tracking(1.2)
                                .foregroundStyle(FirstWordColors.warmIvory.opacity(0.75))
                        }
                    }
                    Text("Before the world gets your attention, let the Word of God have yours.")
                        .font(FirstWordFont.serif(25, weight: .semibold))
                        .foregroundStyle(FirstWordColors.warmIvory)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Encounter daily Scripture right from your iPhone Lock Screen, work through paired New & Old Testament readings every day, and keep every journal note strictly offline.")
                        .font(FirstWordFont.sans(14.5))
                        .foregroundStyle(FirstWordColors.warmIvory.opacity(0.84))
                }
            }

            EditorialCard {
                VStack(alignment: .leading, spacing: 12) {
                    featureRow(icon: "checkmark.seal.fill", title: "100% Offline, No Account Needed", body: "Complete Berean Standard Bible (BSB) and King James Version (KJV) texts are pre-installed on your iPhone.")
                    Divider()
                    featureRow(icon: "rectangle.split.2x1.fill", title: "Paired Study Guide Discipline", body: "Read both a New Testament portion and an Old Testament portion each day with independent checkoffs.")
                    Divider()
                    featureRow(icon: "lock.iphone", title: "Lock Screen Scripture First", body: "Pin our Lock Screen Widget and enable dawn reminders so Scripture meets you before unlocking.")
                }
            }
        }
    }

    private var planAndTranslationStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("CHOOSE BIBLE & PLAN")
                .font(FirstWordFont.sans(12, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(FirstWordColors.secondary)
            Text("Tailor your offline annual journey")
                .font(FirstWordFont.serif(24, weight: .semibold))
                .foregroundStyle(FirstWordColors.textPrimary)

            EditorialCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("BUNDLED TRANSLATION")
                        .font(FirstWordFont.sans(11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.textSecondary)

                    ForEach([
                        ("BSB", "Berean Standard Bible (CC0 Public Domain)"),
                        ("KJV", "King James Version (1769)")
                    ], id: \.0) { code, label in
                        Button {
                            selectedTranslation = code
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(code)
                                        .font(FirstWordFont.sans(15, weight: .bold))
                                        .foregroundStyle(FirstWordColors.textPrimary)
                                    Text(label)
                                        .font(FirstWordFont.sans(12.5))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                }
                                Spacer()
                                Image(systemName: selectedTranslation == code ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedTranslation == code ? FirstWordColors.completedGreen : FirstWordColors.outline)
                                    .font(.title3)
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            EditorialCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("READING PLAN")
                        .font(FirstWordFont.sans(11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.textSecondary)

                    ForEach(ReadingPlanType.allCases) { plan in
                        Button {
                            selectedPlan = plan
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: selectedPlan == plan ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedPlan == plan ? FirstWordColors.completedGreen : FirstWordColors.outline)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(plan.displayName)
                                        .font(FirstWordFont.sans(15, weight: .semibold))
                                        .foregroundStyle(FirstWordColors.textPrimary)
                                    Text(plan.descriptionText)
                                        .font(FirstWordFont.sans(12.5))
                                        .foregroundStyle(FirstWordColors.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var scheduleAndLockScreenStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("START DATE & LOCK SCREEN")
                .font(FirstWordFont.sans(12, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(FirstWordColors.secondary)
            Text("Set your daily cadence")
                .font(FirstWordFont.serif(24, weight: .semibold))
                .foregroundStyle(FirstWordColors.textPrimary)

            EditorialCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("WHEN SHOULD DAY 1 BEGIN?")
                        .font(FirstWordFont.sans(11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(FirstWordColors.textSecondary)

                    Toggle("Start from January 1 (calendar alignment)", isOn: $startFromJan1)
                        .tint(FirstWordColors.completedGreen)
                        .font(FirstWordFont.sans(14.5))
                    Text(startFromJan1 ? "Begins Jan 1 of the current year." : "Starts a fresh 365-day journey today — ideal when beginning mid-year.")
                        .font(FirstWordFont.sans(12.5))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
            }

            EditorialCard {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Daily Lock-Screen Scripture Reminder", isOn: $enableNotifications)
                        .tint(FirstWordColors.completedGreen)
                        .font(FirstWordFont.sans(15, weight: .semibold))

                    if enableNotifications {
                        DatePicker("Morning Reminder Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                            .font(FirstWordFont.sans(14.5))
                    }

                    Text("After setup, you can add our FIRST WORD Lock Screen Widget (touch & hold your Lock Screen -> Customize) and configure optional Shortcuts wallpaper art in Settings.")
                        .font(FirstWordFont.sans(12.5))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
            }
        }
    }

    private func featureRow(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(FirstWordColors.secondary)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(FirstWordFont.sans(14.5, weight: .semibold))
                    .foregroundStyle(FirstWordColors.textPrimary)
                Text(body)
                    .font(FirstWordFont.sans(13))
                    .foregroundStyle(FirstWordColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func finishSetup() {
        isSubmitting = true
        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let today = SimpleCalendarDate.today(timeZoneIdentifier: TimeZone.current.identifier)
        let start = startFromJan1 ? SimpleCalendarDate(year: today.year, month: 1, day: 1) : today
        Task {
            await appState.completeOnboarding(
                translationId: selectedTranslation,
                planType: selectedPlan,
                startDate: start,
                enableReminder: enableNotifications,
                reminderHour: comps.hour ?? 6,
                reminderMinute: comps.minute ?? 30
            )
            isSubmitting = false
        }
    }
}
