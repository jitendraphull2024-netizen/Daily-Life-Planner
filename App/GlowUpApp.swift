import SwiftUI
import UserNotifications

@main
struct GlowUpApp: App {
    @State private var store = Store.shared
    @Environment(\.scenePhase) private var scene
    @AppStorage("lastRefresh") private var lastRefresh = 0.0
    init() {
        GlowShortcuts.updateAppShortcutParameters()
        UNUserNotificationCenter.current().delegate = NotificationHandler.shared
        Reminders.registerActions()
    }
    var body: some Scene {
        WindowGroup {
            RootView().environment(store).preferredColorScheme(.dark).tint(Theme.mango)
                .onChange(of: scene, initial: true) { _, new in
                    if new != .active { store.saveNow() }
                    guard new == .active, store.state.onboarded, !CommandLine.arguments.contains("-demo") else { return }
                    store.pinLesson()          // a new lesson each day the app is opened
                    store.refreshReminders()
                    if Date.now.timeIntervalSince1970 - lastRefresh > 43200 {   // new lines on the alarms twice a day at most
                        lastRefresh = Date.now.timeIntervalSince1970
                        Alarms.shared.reschedule(store.state, store.content)
                    }
                    Task { await store.monthlyUpdate() }
                }
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    var body: some View {
        @Bindable var store = store
        if store.state.onboarded {
            TabView(selection: $store.tab) {
                Tab("Today", systemImage: "bolt.fill", value: "today") { TodayView() }
                Tab("Train", systemImage: "dumbbell.fill", value: "train") { TrainView() }
                Tab("Fuel", systemImage: "fork.knife", value: "fuel") { FuelView() }
                Tab("Learn", systemImage: "book.fill", value: "learn") { LearnView() }
                Tab("Me", systemImage: "chart.line.uptrend.xyaxis", value: "me") { MeView() }
            }
            .fullScreenCover(item: $store.playing) { PlayerView(workout: $0, steps: store.steps($0)) }
            .onAppear {
                let a = CommandLine.arguments
                if let i = a.firstIndex(of: "-tab"), a.count > i + 1 { store.tab = a[i + 1] }
                if a.contains("-player") || a.contains("-finish") { store.playing = store.nextWorkout }
            }
        } else { OnboardingView() }
    }
}
