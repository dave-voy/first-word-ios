import SwiftUI
import UserNotifications

final class NotificationAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var onDeepLink: ((URL) -> Void)?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let rawURL = response.notification.request.content.userInfo["url"] as? String,
           let url = URL(string: rawURL) {
            Task { @MainActor in
                onDeepLink?(url)
            }
        }
        completionHandler()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}

@main
public struct FirstWordApp: App {
    @UIApplicationDelegateAdaptor(NotificationAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()

    public init() {}

    public var body: some Scene {
        WindowGroup {
            RootContentView()
                .environment(appState)
                .preferredColorScheme(appState.colorSchemeOverride)
                .onOpenURL { url in
                    appState.handleDeepLink(url)
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task { await appState.reloadAll() }
                    }
                }
                .task {
                    appDelegate.onDeepLink = { url in
                        appState.handleDeepLink(url)
                    }
                    await appState.bootstrap()
                }
        }
    }
}

private struct RootContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState
        Group {
            if !appState.isReady {
                VStack(spacing: 14) {
                    DawnBibleMark(size: 46)
                    Text("FIRST WORD")
                        .font(FirstWordFont.sans(14, weight: .bold))
                        .tracking(2.0)
                        .foregroundStyle(FirstWordColors.primary)
                    Text("Before the world gets your attention...")
                        .font(FirstWordFont.serif(16, italic: true))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FirstWordColors.background.ignoresSafeArea())
            } else if !appState.preferences.onboardingCompleted {
                OnboardingView()
            } else {
                TabView(selection: $state.selectedTab) {
                    TodayView()
                        .tabItem { Label(PrimaryTab.today.title, systemImage: PrimaryTab.today.iconName) }
                        .tag(PrimaryTab.today)

                    BibleBrowserView()
                        .tabItem { Label(PrimaryTab.bible.title, systemImage: PrimaryTab.bible.iconName) }
                        .tag(PrimaryTab.bible)

                    JourneyView()
                        .tabItem { Label(PrimaryTab.journey.title, systemImage: PrimaryTab.journey.iconName) }
                        .tag(PrimaryTab.journey)

                    JournalView()
                        .tabItem { Label(PrimaryTab.journal.title, systemImage: PrimaryTab.journal.iconName) }
                        .tag(PrimaryTab.journal)

                    SettingsView()
                        .tabItem { Label(PrimaryTab.settings.title, systemImage: PrimaryTab.settings.iconName) }
                        .tag(PrimaryTab.settings)
                }
                .tint(FirstWordColors.primary)
                .fullScreenCover(item: $state.activeReadingRoute) { route in
                    ReadingView(route: route)
                        .environment(appState)
                }
            }
        }
    }
}
