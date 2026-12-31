import Foundation
import UserNotifications
import AlarmKit
import AppIntents
import ActivityKit
import SwiftUI

// MARK: Notifications

enum Reminders {
    static func ask() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false }

    static func registerActions() {
        let drink = UNNotificationAction(identifier: "drink", title: "Drank a glass")
        let go = UNNotificationAction(identifier: "go", title: "Start workout", options: .foreground)
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: "water", actions: [drink], intentIdentifiers: []),
            UNNotificationCategory(identifier: "workout", actions: [go], intentIdentifiers: [])])
    }

    static func reschedule(_ s: AppState, _ c: Content) async {
        let center = UNUserNotificationCenter.current()
        guard s.onboarded, await center.notificationSettings().authorizationStatus == .authorized else { return }
        center.removeAllPendingNotificationRequests()
        for r in Engine.reminders(s, c, seed: Int(Date.now.timeIntervalSince1970 / 3600)) {
            let n = UNMutableNotificationContent()
            n.title = r.slot.title; n.body = r.body; n.sound = .default
            n.categoryIdentifier = r.slot.rawValue; n.threadIdentifier = r.slot.rawValue
            let when = DateComponents(hour: r.hour, minute: r.minute, weekday: r.weekday)
            try? await center.add(UNNotificationRequest(identifier: r.id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
        }
        let key = Engine.dayKey(.now)
        if let d = s.days[key], d.promised, !d.lessonDone, let l = c.lessons.first(where: { $0.id == d.lesson }) {
            var when = Calendar.current.dateComponents([.year, .month, .day], from: .now); when.hour = 20; when.minute = 0
            if let date = Calendar.current.date(from: when), date > .now {
                let n = UNMutableNotificationContent(); n.title = "You said you'd do this"; n.body = l.action; n.sound = .default; n.categoryIdentifier = "learn"
                try? await center.add(UNNotificationRequest(identifier: "promise", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
            }
        }
        // Gentle nudges that only fire if the app stays closed; opening it pushes them back.
        for (day, text) in zip([3, 7, 14], Engine.lines(c, "comeback", tones: s.profile.tones, count: 3, seed: Int.random(in: 0...9999))) {
            let n = UNMutableNotificationContent(); n.title = "Still in your corner"; n.body = text; n.sound = .default
            try? await center.add(UNNotificationRequest(identifier: "comeback-\(day)", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(day) * 86400, repeats: false)))
        }
    }

    static func timerDone(in seconds: TimeInterval, body: String) {
        guard seconds > 1 else { return }
        let n = UNMutableNotificationContent(); n.title = "Time"; n.body = body; n.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "timer", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
    }
    static func cancelTimer() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["timer"]) }
}

final class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationHandler()
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        let action = r.actionIdentifier, category = r.notification.request.content.categoryIdentifier
        await MainActor.run {
            let store = Store.shared
            if action == "drink" { store.drink() }
            else if action == "go" { store.tab = "today"; store.playing = store.nextWorkout }
            else if category == "learn" { store.tab = "learn" }
            else if category == "lunch" { store.tab = "fuel" }
            else { store.tab = "today" }
        }
    }
}

// MARK: Alarms

nonisolated struct GlowAlarmData: AlarmMetadata {}

struct StartWorkoutIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Start workout"
    static let openAppWhenRun = true
    func perform() async throws -> some IntentResult {
        await MainActor.run { let s = Store.shared; s.tab = "today"; if s.state.onboarded, s.playing == nil { s.playing = s.nextWorkout } }
        return .result()
    }
}

@MainActor @Observable
final class Alarms {
    static let shared = Alarms()
    var problem: String?
    static let sounds = [("bossfight", "Boss Fight"), ("dhol", "Dhol"), ("sunrise", "Sunrise"), ("system", "iPhone default")]
    private var running: Task<Void, Never>?

    func ask() async -> Bool {
        switch AlarmManager.shared.authorizationState {
        case .authorized: return true
        case .denied: return false
        default: return ((try? await AlarmManager.shared.requestAuthorization()) ?? .denied) == .authorized
        }
    }

    private func configuration(_ kind: String, text: String, sound: String, schedule: Alarm.Schedule) -> AlarmManager.AlarmConfiguration<GlowAlarmData> {
        let stop = AlarmButton(text: "I'm up", textColor: .white, systemImageName: "checkmark")
        let go = AlarmButton(text: "Start workout", textColor: .black, systemImageName: "dumbbell.fill")
        let title = LocalizedStringResource(stringLiteral: text)
        let alert = kind == "workout"
            ? AlarmPresentation.Alert(title: title, stopButton: stop, secondaryButton: go, secondaryButtonBehavior: .custom)
            : AlarmPresentation.Alert(title: title, stopButton: stop)
        let attributes = AlarmAttributes<GlowAlarmData>(presentation: AlarmPresentation(alert: alert), metadata: GlowAlarmData(), tintColor: Theme.mango)
        let intent: (any LiveActivityIntent)? = kind == "workout" ? StartWorkoutIntent() : nil
        let tone: AlertConfiguration.AlertSound = sound == "system" ? .default : .named("\(sound).caf")
        return AlarmManager.AlarmConfiguration<GlowAlarmData>(
            schedule: schedule, attributes: attributes,
            secondaryIntent: intent, sound: tone)
    }

    /// One alarm per weekday, each with its own line, repeating weekly. No internet or app launch needed.
    func reschedule(_ s: AppState, _ c: Content) {
        let previous = running
        running = Task { await previous?.value; await apply(s, c) }
    }
    private func apply(_ s: AppState, _ c: Content) async {
        let manager = AlarmManager.shared
        guard manager.authorizationState == .authorized else {
            problem = s.alarms.contains(where: \.on) ? "Alarms are not allowed yet. Turn them on in Settings > Apps > GlowUp." : nil
            return
        }
        problem = nil
        let old = ((try? manager.alarms) ?? []).filter { $0.state != .alerting }
        for a in old { try? manager.cancel(id: a.id) }
        let days: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        for (i, a) in s.alarms.enumerated() where a.on {
            let texts = Engine.lines(c, a.kind == "workout" ? "workout" : "alarmWake", tones: s.profile.tones, count: 7, seed: Int(Date.now.timeIntervalSince1970 / 3600) + i)
            for d in a.weekdays.sorted() {
                for extra in a.backup ? [0, 10] : [0] {
                    let total = a.hour * 60 + a.minute + extra
                    let day = days[(d - 1 + total / 1440) % 7]
                    let when = Alarm.Schedule.relative(.init(time: .init(hour: total / 60 % 24, minute: total % 60), repeats: .weekly([day])))
                    let text = extra == 0 ? texts[d - 1] : "Backup alarm. We knew. Up!"
                    do { _ = try await manager.schedule(id: UUID(), configuration: configuration(a.kind, text: text, sound: a.sound, schedule: when)) }
                    catch { problem = "iOS refused one of your alarms (\(error.localizedDescription)). Check it before you sleep." }
                }
            }
        }
    }
    func test(_ a: AlarmSetting) async {
        guard await ask() else { problem = "Alarms are not allowed yet. Turn them on in Settings > Apps > GlowUp."; return }
        do { _ = try await AlarmManager.shared.schedule(id: UUID(), configuration: configuration(a.kind, text: "Test alarm. It works!", sound: a.sound, schedule: .fixed(.now.addingTimeInterval(10)))) }
        catch { problem = "Test alarm failed: \(error.localizedDescription)" }
    }
}
