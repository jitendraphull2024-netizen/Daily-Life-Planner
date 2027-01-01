import Foundation
import Observation

@MainActor @Observable
final class Store {
    static let shared = Store()
    var state: AppState { didSet { scheduleSave() } }
    private(set) var content: Content
    let program: Program
    let library: [String: Exercise]
    var tab = "today"
    var playing: Workout?
    var updateStatus = ""
    var saveError: String?
    private(set) var feed: Feed
    private(set) var loadingFeed = false
    private(set) var feedStatus = ""
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    private let persists: Bool

    static var folder: URL {
        let u = URL.applicationSupportDirectory.appending(path: "GlowUp")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    static var stateFile: URL { folder.appending(path: "state.json") }
    static var contentFile: URL { folder.appending(path: "content.json") }

    static func bundled<T: Decodable>(_ name: String, _ type: T.Type) -> T {
        let url = Bundle.main.url(forResource: name, withExtension: "json")!
        return try! JSONDecoder().decode(type, from: Data(contentsOf: url))   // covered by a unit test
    }

    init(demo: Bool = CommandLine.arguments.contains("-demo")) {
        persists = !demo
        feed = demo ? Self.demoFeed() : FeedLoader.cached()
        program = Self.bundled("program", Program.self)
        library = Dictionary(uniqueKeysWithValues: program.exercises.map { ($0.id, $0) })
        let base = Self.bundled("content", Content.self)
        if let d = try? Data(contentsOf: Self.contentFile), let c = try? JSONDecoder().decode(Content.self, from: d), c.isUsable, c.version > base.version {
            content = c
        } else { content = base }
        if demo { state = Self.demoState() } else if let d = try? Data(contentsOf: Self.stateFile) {
            if let s = AppState.read(d) { state = s } else {
                // Keep the unreadable file instead of overwriting someone's history.
                try? FileManager.default.copyItem(at: Self.stateFile, to: Self.folder.appending(path: "state-unreadable-\(Int(Date().timeIntervalSince1970)).json"))
                state = AppState()
            }
        } else { state = AppState() }
        if state.contentURL.isEmpty, !demo { state.contentURL = Bundle.main.object(forInfoDictionaryKey: "GlowUpContentURL") as? String ?? "" }
        if demo, let i = CommandLine.arguments.firstIndex(of: "-theme"), CommandLine.arguments.count > i + 1 { state.theme = CommandLine.arguments[i + 1] }
        ThemeBox.shared.palette = .named(state.theme)
    }

    /// Bursts of changes (steppers, sliders) become one disk write.
    private func scheduleSave() {
        guard persists else { return }
        pendingSave?.cancel()
        pendingSave = Task { try? await Task.sleep(for: .milliseconds(400)); if !Task.isCancelled { saveNow() } }
    }
    func saveNow() {
        guard persists else { return }
        pendingSave?.cancel()
        do { try JSONEncoder().encode(state).write(to: Self.stateFile, options: .atomic); saveError = nil; shareWithWidget() }
        catch { saveError = "Couldn't save: \(error.localizedDescription)" }
    }

    // MARK: Plan

    var phase: Phase { program.phases[min(state.phaseIndex, program.phases.count - 1)] }
    var nextWorkout: Workout { phase.workouts[state.sessionInPhase % phase.workouts.count] }
    var phaseTotal: Int { Engine.totalSessions(phase, days: state.profile.daysPerWeek) }
    var phaseProgress: Double { min(1, Double(state.sessionInPhase) / Double(phaseTotal)) }
    var trainedToday: Bool { state.sessions.contains { Calendar.current.isDateInToday($0.date) } }
    var drop: Drop {
        let m = Calendar.current.component(.month, from: .now)
        return content.drops.first { $0.month == m } ?? content.drops[0]
    }
    func steps(_ w: Workout) -> [Step] {
        let p = program.phases.first { $0.workouts.contains(w) } ?? phase
        return Engine.fit(program.extras.contains(w) ? 0 : state.length) { v in
            Engine.steps(for: w, phase: p, session: p.id == phase.id ? state.sessionInPhase : 0, days: state.profile.daysPerWeek, difficulty: state.difficulty,
                         lowImpact: state.profile.lowImpact, library: library, upgrades: program.upgrades, gear: state.profile.gear, volume: v)
        }
    }
    func finish(_ w: Workout, minutes: Int, rating: Rating) {
        var s = state
        s.sessions.append(Session(date: .now, workoutID: w.id, name: w.name, minutes: minutes, rating: rating))
        s.xp += 100
        s.difficulty = Engine.adjust(s.difficulty, rating)
        let lifts = w.items.map(\.ex).filter { (library[$0]?.db ?? 0) > 0 }
        if rating == .easy { s.bump.formUnion(lifts) } else { s.bump.subtract(lifts) }
        if phase.workouts.contains(w) {
            s.sessionInPhase += 1
            if s.sessionInPhase >= phaseTotal {
                s.sessionInPhase = 0
                if s.phaseIndex + 1 < program.phases.count { s.phaseIndex += 1 } else { s.phaseIndex = max(0, program.phases.count - 2); s.newGamePlus += 1 }
            }
        }
        state = s
        refreshReminders()
    }

    // MARK: Day log

    var today: DayLog {
        get { state.days[Engine.dayKey(.now)] ?? DayLog() }
        set { state.days[Engine.dayKey(.now)] = newValue }
    }
    func drink(_ n: Int = 1) { var t = today; t.water = max(0, t.water + n); today = t; if n > 0, t.water <= 8 { state.xp += 5 } }
    func toggle(_ m: Meal) {
        var t = today
        if t.meals.remove(m.id) != nil { t.protein = max(0, t.protein - m.protein); state.xp = max(0, state.xp - 10) }
        else { t.meals.insert(m.id); t.protein += m.protein; state.xp += 10 }
        today = t
    }
    var plate: [Meal] {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        return Engine.plate(content.meals, foods: state.profile.foods, day: day, swaps: today.swaps)
    }
    var challengeCount: Int {
        let prefix = String(Engine.dayKey(.now).prefix(7))
        return state.days.filter { $0.key.hasPrefix(prefix) && $0.value.challenge }.count
    }

    func setTheme(_ id: String) { ThemeBox.shared.palette = .named(id); state.theme = id; saveNow() }
    var snapshot: Snapshot {
        let l = lesson, t = today, key = Engine.dayKey(.now), target = state.profile.daysPerWeek
        return Snapshot(day: key, lesson: l?.title ?? "", action: l?.action ?? "", source: l?.source ?? "", workout: nextWorkout.name, phase: phase.name, trained: trainedToday,
                        week: Engine.sessionsThisWeek(state.sessions, now: .now), target: target, streak: Engine.streak(state.sessions, target: target, now: .now),
                        water: t.water, waterDay: key, progress: phaseProgress, theme: state.theme, protein: t.protein, proteinTarget: Engine.targets(state.profile)?.protein ?? 0,
                        challenge: drop.challenge, level: Engine.level(state.xp).title, meals: plate.map(\.name))
    }
    private func shareWithWidget() { if state.onboarded, Snapshot.folder != nil { snapshot.save() } }
    /// Counts glasses that were tapped on the widget while the app was closed.
    func collectWidgetTaps() { let n = Snapshot.takePending(); if n > 0 { for _ in 0..<n { drink() }; saveNow() } }
    func logWeight(_ kg: Double) {
        guard (30...300).contains(kg) else { return }
        // Repeat syncs on one day replace the earlier weight.
        if let i = state.measures.lastIndex(where: { Calendar.current.isDateInToday($0.date) }) { state.measures[i].weight = kg } else { state.measures.append(Measure(date: .now, weight: kg)) }
        state.profile.weightKg = kg
    }

    // MARK: Learning

    var lesson: Lesson? {
        let recent = state.days.sorted { $0.key < $1.key }.compactMap { $0.key == Engine.dayKey(.now) ? nil : $0.value.lesson }
        return Engine.lesson(content.lessons, learned: state.learned, recent: recent, today: today.lesson)
    }
    var lessonDoneToday: Bool { today.lessonDone }
    /// Pins today's lesson so finishing it doesn't swap it for another.
    func pinLesson() { if today.lesson == nil, let l = lesson { today.lesson = l.id } }
    func promiseLesson() { pinLesson(); today.promised = true; refreshReminders() }
    func completeLesson() {
        pinLesson()
        guard !today.lessonDone, let l = lesson else { return }
        var s = state, d = today
        d.lessonDone = true; s.days[Engine.dayKey(.now)] = d; s.learned.insert(l.id); s.xp += 20
        state = s; refreshReminders()
    }
    func toggleSaved(_ l: Lesson) { if state.saved.remove(l.id) == nil { state.saved.insert(l.id) } }
    var learnStreak: Int {
        let cal = Calendar.current
        func did(_ back: Int) -> Bool { cal.date(byAdding: .day, value: -back, to: .now).map { state.days[Engine.dayKey($0)]?.lessonDone == true } ?? false }
        var n = did(0) ? 1 : 0, i = 1
        while did(i) { n += 1; i += 1 }
        return n
    }
    /// The only place in the app that goes online, and only because you pressed the button.
    /// Everything loads at the same time and gives up after ten seconds.
    func getFresh() async {
        guard !loadingFeed else { return }
        loadingFeed = true; feedStatus = ""; updateStatus = ""; defer { loadingFeed = false }
        async let fresh = FeedLoader.refresh(feed)
        async let pack = FeedLoader.contentPack(state.contentURL)
        let (r, p) = await (fresh, pack)
        feed = r.feed
        var extra = ""
        if case .file(let data, let tag) = p {
            let before = content.version
            if (try? install(data)) != nil { UserDefaults.standard.set(tag, forKey: "contentTag") }
            if content.version > before { extra = " New lessons, meals and jokes are in." }
        }
        switch r.ok {
        case 0: feedStatus = (p.reached ? "The news sources didn't answer." : "Couldn't reach the web. Everything you have still works.") + extra
        case FeedLoader.sources.count + 1: feedStatus = "All fresh." + extra
        default: feedStatus = "Some sources didn't answer. The rest is fresh." + extra
        }
    }
    static func demoFeed() -> Feed {
        Feed(updated: .now, headlines: [Headline(title: "Sample headline about short daily walks", link: "https://www.sciencedaily.com/", topic: "Fitness", date: .now)],
             books: [Book(key: "/", title: "Sample book title", author: "Sample Author", year: 2026)])
    }

    // MARK: Reminders and content

    func refreshReminders() { let s = state, c = content; Task { await Reminders.reschedule(s, c) } }

    func install(_ data: Data) throws {
        guard data.count < 2_000_000, let c = try? JSONDecoder().decode(Content.self, from: data), c.isUsable else {
            updateStatus = "That file isn't valid GlowUp content. Nothing changed."; throw CocoaError(.fileReadCorruptFile)
        }
        guard c.version > content.version else { updateStatus = "You already have the latest content."; return }
        try data.write(to: Self.contentFile, options: .atomic)
        content = c
        updateStatus = "Fresh content installed, version \(c.version)."
        refreshReminders()
    }
    func restore(_ data: Data) -> Bool {
        guard let s = AppState.read(data) else { return false }
        state = s; refreshReminders(); return true
    }

    static func demoState() -> AppState {
        var s = AppState(); s.onboarded = true; s.profile.name = "JP"; s.profile.gear = ["dumbbells", "barbell"]; s.xp = 1240; s.sessionInPhase = 7
        let cal = Calendar.current
        for w in 0..<6 { for d in [1, 3, 5] { if w > 0 || d == 1 {
            s.sessions.append(Session(date: cal.date(byAdding: .day, value: -(w * 7 + d), to: .now)!, workoutID: "s1", name: "The Couch", minutes: 24, rating: .good)) } } }
        for i in 0..<7 { s.measures.append(Measure(date: cal.date(byAdding: .day, value: -42 + i * 7, to: .now)!, weight: 76 - Double(i) * 0.4, waist: 88 - Double(i) * 0.5, shoulders: 114 + Double(i) * 0.4)) }
        s.days[Engine.dayKey(.now)] = DayLog(water: 4, meals: [], protein: 46)
        s.alarms = [AlarmSetting(label: "Wake up", kind: "wake", hour: 6, minute: 30, weekdays: [2, 3, 4, 5, 6], backup: true),
                    AlarmSetting(label: "Workout", kind: "workout", hour: 18, minute: 30, weekdays: [2, 4, 6], sound: "dhol")]
        return s
    }
}
