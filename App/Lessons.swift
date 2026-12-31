import SwiftUI
import AVFoundation
import AppIntents

// MARK: Spoken lessons (on-device voice, no internet)

@MainActor @Observable
final class Narrator: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Narrator()
    private(set) var playing: [String] = []
    private(set) var paused = false
    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var last: ObjectIdentifier?

    override init() { super.init(); synth.delegate = self }
    private static let voice: AVSpeechSynthesisVoice? = {
        let mine = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        let top = mine.map(\.quality.rawValue).max() ?? 0, region = "en-" + (Locale.current.region?.identifier ?? "IN")
        let best = mine.filter { $0.quality.rawValue == top }
        return best.first { $0.language == region } ?? AVSpeechSynthesisVoice(language: region) ?? best.first
    }()
    func toggle(_ lessons: [Lesson]) {
        let ids = lessons.map(\.id)
        if playing == ids { if paused { synth.continueSpeaking(); paused = false } else { synth.pauseSpeaking(at: .word); paused = true }; return }
        stop()
        guard !lessons.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        playing = ids
        for l in lessons {
            for (text, pause) in [(l.title, 0.8), (l.idea, 0.8), ("Here's an example. " + l.example, 0.8), ("Do this today. " + l.action, 1.0), ("And think about this. " + l.reflect, 2.0), ("That idea comes from \(l.source), \(l.author).", 1.2)] {
                let u = AVSpeechUtterance(string: text); u.voice = Self.voice; u.rate = 0.48; u.postUtteranceDelay = pause
                last = ObjectIdentifier(u); synth.speak(u)
            }
        }
    }
    func stop() { last = nil; synth.stopSpeaking(at: .immediate); playing = []; paused = false; try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        let id = ObjectIdentifier(u)
        Task { @MainActor in if self.last == id { self.stop() } }
    }
}
struct ListenButton: View {
    let lessons: [Lesson]; let title: String
    @State private var n = Narrator.shared
    init(lessons: [Lesson], title: String = "Listen") { self.lessons = lessons; self.title = title }
    var body: some View {
        let on = n.playing == lessons.map(\.id) && !lessons.isEmpty
        Button(on ? (n.paused ? "Resume" : "Pause") : title, systemImage: on && !n.paused ? "pause.fill" : "headphones") { n.toggle(lessons) }.disabled(lessons.isEmpty)
    }
}

// MARK: The five-minute lesson

struct LessonFlow: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson
    @State private var page = 0
    @State private var recall = ""
    @State private var note = ""
    @State private var reveal = false
    init(lesson: Lesson) { self.lesson = lesson }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in Capsule().fill(i <= page ? Theme.mango : Theme.line).frame(height: 5) }
                Button("Close lesson", systemImage: "xmark") { leave() }.labelStyle(.iconOnly).foregroundStyle(Theme.cream).frame(width: 44, height: 44)
            }.padding(.horizontal, 20)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch page {
                    case 0: head("The idea"); big(lesson.title); prose(lesson.idea); Text("From \(lesson.source), \(lesson.author)").foregroundStyle(Theme.muted); ListenButton(lessons: [lesson]).buttonStyle(.bordered)
                    case 1: head("What it looks like"); prose(lesson.example)
                    case 2:
                        head("Say it back"); big("No peeking. What was the idea?")
                        field("In your own words", $recall)
                        if reveal { prose(lesson.idea); Text("Close enough counts. Pulling it from memory is what makes it stick.").foregroundStyle(Theme.muted) } else { Button("Check") { withAnimation { reveal = true } }.buttonStyle(.bordered) }
                    case 3: head("Think"); big(lesson.reflect); field("One honest line. Only you see this.", $note)
                    default: head("Do this today"); big(lesson.action); Text("The reading was the easy part.").foregroundStyle(Theme.muted)
                    }
                }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
            }.scrollDismissesKeyboard(.interactively)
            VStack(spacing: 10) {
                if page < 4 { Button("Next") { withAnimation { page += 1 } }.buttonStyle(BigButton()) }
                else {
                    Button("I'll do it today") { store.promiseLesson(); leave() }.buttonStyle(BigButton())
                    Button("I already did it") { store.completeLesson(); leave() }.font(.headline).foregroundStyle(Theme.mint).frame(minHeight: 44)
                }
            }.padding(20)
        }.background(Theme.backdrop).onAppear { note = store.state.notes[lesson.id] ?? "" }.sensoryFeedback(.selection, trigger: page)
    }
    private func leave() {
        let n = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if n != store.state.notes[lesson.id] ?? "" { store.state.notes[lesson.id] = n.isEmpty ? nil : n }
        Narrator.shared.stop(); dismiss()
    }
    private func head(_ t: String) -> some View { Text(t).font(.headline).foregroundStyle(Theme.mango) }
    private func big(_ t: String) -> some View { Text(t).font(.system(.largeTitle, design: .serif, weight: .bold)).foregroundStyle(Theme.cream).fixedSize(horizontal: false, vertical: true) }
    private func prose(_ t: String) -> some View { Text(t).font(.system(.title2, design: .serif)).foregroundStyle(Theme.cream).lineSpacing(6) }
    private func field(_ t: String, _ v: Binding<String>) -> some View { TextField(t, text: v, axis: .vertical).lineLimit(3...8).padding(16).background(Theme.card, in: .rect(cornerRadius: 16)) }
}

// MARK: Weekly review

struct ReviewView: View {
    @Environment(Store.self) private var store
    var body: some View {
        let r = Engine.review(store.state, now: .now)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) { Text("The win").font(.headline).foregroundStyle(Theme.mint); Text(r.win).font(.title3.weight(.semibold)).foregroundStyle(Theme.cream) }.panel()
                VStack(alignment: .leading, spacing: 8) { Text("One change for next week").font(.headline); Text(r.tweak).font(.title3.weight(.semibold)) }.foregroundStyle(Theme.plum).panel(Theme.mango)
                VStack(spacing: 14) {
                    row("Workouts", "\(r.workouts) of \(r.target)"); row("Minutes trained", "\(r.minutes)"); row("Lessons done", "\(r.lessons) of 7")
                    row("Water a day", String(format: "%.1f glasses", r.water))
                    if r.protein > 0, !store.state.profile.hideNumbers { row("Protein on logged days", "\(r.protein) g") }
                    if r.steps > 0 { row("Steps a day", r.steps.formatted()) }
                    if let w = r.weight, !store.state.profile.hideNumbers { row("Weight", String(format: "%+.1f kg", w)) }
                }.panel()
                Text("The last seven days, worked out on your phone.").font(.footnote).foregroundStyle(Theme.muted)
            }.padding(18)
        }.screen("Weekly review")
    }
    private func row(_ a: String, _ b: String) -> some View { HStack { Text(a).foregroundStyle(Theme.muted); Spacer(); Text(b).font(.headline).foregroundStyle(Theme.cream) } }
}

// MARK: Shortcuts and Siri. Apple's Shortcuts app can read Health and hand values to these.

struct LogWeightIntent: AppIntent {
    static let title: LocalizedStringResource = "Log weight"
    @Parameter(title: "Weight in kg") var kilograms: Double
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Store.shared.logWeight(kilograms); Store.shared.saveNow() }
        return .result(dialog: "Weight logged.")
    }
}
struct LogStepsIntent: AppIntent {
    static let title: LocalizedStringResource = "Log steps"
    @Parameter(title: "Steps today") var steps: Int
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { let s = Store.shared; var t = s.today; t.steps = min(200_000, max(0, steps)); s.today = t; s.saveNow() }
        return .result(dialog: "Steps logged.")
    }
}
struct DrinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Log a glass of water"
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let n = await MainActor.run { Store.shared.drink(); Store.shared.saveNow(); return Store.shared.today.water }
        return .result(dialog: "That's glass number \(n).")
    }
}
struct GlowShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: DrinkIntent(), phrases: ["Log water in \(.applicationName)"], shortTitle: "Log water", systemImageName: "drop.fill")
        AppShortcut(intent: StartWorkoutIntent(), phrases: ["Start my workout in \(.applicationName)"], shortTitle: "Start workout", systemImageName: "dumbbell.fill")
        AppShortcut(intent: LogWeightIntent(), phrases: ["Log my weight in \(.applicationName)"], shortTitle: "Log weight", systemImageName: "scalemass.fill")
    }
}
