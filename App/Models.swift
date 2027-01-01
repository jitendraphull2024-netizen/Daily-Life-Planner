import Foundation

// MARK: Bundled program

struct Exercise: Codable, Identifiable, Hashable {
    let id, name, pose, unit, muscle: String
    let cues: [String]
    let vibe: String
    let db: Int
    let low: String?
    let perSide: Bool
    var isTimed: Bool { unit == "time" }
}
struct WorkoutItem: Codable, Hashable { let ex: String; let sets, amount, rest: Int }
enum WorkoutFormat: String, Codable { case sets, circuit, boss, deck, ladder }
struct Workout: Codable, Identifiable, Hashable {
    let id, name: String
    let format: WorkoutFormat
    let blurb: String
    let items: [WorkoutItem]
    let boss: String
    let rounds: Int
}
struct Phase: Codable, Identifiable { let id, name, tag: String; let weeks: Int; let db: Bool; let goal: String; let workouts: [Workout] }
/// Swaps a move for a better one once the person owns the equipment. Only used from the V-taper phase on.
struct Upgrade: Codable { let ex, to, needs: String; let amount: Int }
struct Program: Codable { let exercises: [Exercise]; let phases: [Phase]; let upgrades: [Upgrade]; let extras: [Workout] }

// MARK: Updatable content

struct Line: Codable, Hashable { let tone, text: String }
struct Tip: Codable, Hashable, Identifiable { let tag, title, body: String; var id: String { title } }
struct Lesson: Codable, Hashable, Identifiable { let id, topic, title, idea, example, action, reflect, source, author: String }
struct Meal: Codable, Hashable, Identifiable { let name, kind, slot: String; let protein, kcal: Int; let how: String; var id: String { name } }
struct Drop: Codable, Hashable { let month: Int; let title, challenge: String; let target: Int; let note: String }
struct Content: Codable {
    let schema, version: Int
    let updated: String
    let lines: [String: [Line]]
    let lessons: [Lesson]
    let hacks, glow: [Tip]
    let meals: [Meal]
    let drops: [Drop]

    static let requiredLines = ["wake", "alarmWake", "water", "lunch", "move", "workout", "evening", "sleep", "learn", "comeback", "done"]
    /// A bad monthly file must never replace good content.
    var isUsable: Bool {
        schema == 1 && Self.requiredLines.allSatisfy { !(lines[$0] ?? []).isEmpty }
            && !lessons.isEmpty && Set(lessons.map(\.id)).count == lessons.count && !hacks.isEmpty && !glow.isEmpty && Set(drops.map(\.month)) == Set(1...12)
            && MealSlot.allCases.allSatisfy { s in meals.contains { $0.slot == s.rawValue } }
    }
}

// MARK: User state

enum MealSlot: String, Codable, CaseIterable { case breakfast, lunch, snack, dinner }
enum Goal: String, Codable, CaseIterable {
    case lean, recomp, build
    var title: String { switch self { case .lean: "Lose fat"; case .recomp: "Tone up"; case .build: "Build size" } }
}
enum Sex: String, Codable, CaseIterable { case male, female; var title: String { rawValue.capitalized } }
enum Tone: String, Codable, CaseIterable {
    case brainrot, savage, desi, hype
    var title: String { switch self { case .brainrot: "Brainrot"; case .savage: "Savage"; case .desi: "Desi"; case .hype: "Hype" } }
}
enum Rating: String, Codable, CaseIterable {
    case easy, good, brutal
    var title: String { switch self { case .easy: "Too easy"; case .good: "Just right"; case .brutal: "Brutal" } }
}
struct Profile: Codable, Equatable {
    var name = ""
    var sex = Sex.male
    var age = 25
    var heightCm = 172.0
    var weightKg = 72.0
    var goal = Goal.recomp
    var daysPerWeek = 3
    var gear: Set<String> = []        // dumbbells, barbell, pullup
    var hasDumbbells: Bool { gear.contains("dumbbells") }
    var lowImpact = false
    var hideNumbers = false
    var foods: Set<String> = ["veg", "egg", "chicken"]
    var tones = Set(Tone.allCases)
}
struct Session: Codable, Identifiable { var id = UUID(); let date: Date; let workoutID, name: String; let minutes: Int; let rating: Rating }
struct Measure: Codable, Identifiable { var id = UUID(); let date: Date; var weight, waist, shoulders: Double? }
struct DayLog: Codable { var water = 0; var meals: Set<String> = []; var protein = 0; var challenge = false; var swaps = 0; var lesson: String?; var promised = false; var lessonDone = false; var steps = 0 }
struct Photo: Codable, Identifiable { var id = UUID(); let date: Date; let file: String }

enum Slot: String, Codable, CaseIterable, Identifiable {
    case wake, learn, water, lunch, move, workout, evening, sleep
    var id: String { rawValue }
    var title: String {
        switch self {
        case .wake: "Good morning"; case .learn: "Today's idea"; case .water: "Water break"; case .lunch: "Lunch check"; case .move: "Get up"
        case .workout: "Workout time"; case .evening: "Daily check-in"; case .sleep: "Wind down"
        }
    }
    var icon: String {
        switch self {
        case .wake: "sunrise.fill"; case .learn: "book.fill"; case .water: "drop.fill"; case .lunch: "fork.knife"; case .move: "figure.walk"
        case .workout: "dumbbell.fill"; case .evening: "checkmark.seal.fill"; case .sleep: "moon.zzz.fill"
        }
    }
}
struct SlotSetting: Codable, Equatable { var on = true; var hour: Int; var minute: Int }
struct AlarmSetting: Codable, Identifiable, Equatable {
    var id = UUID()
    var label: String
    var kind: String            // "wake" or "workout": picks the pool of funny lines
    var hour, minute: Int
    var weekdays: Set<Int>      // 1 = Sunday
    var on = true
    var sound = "bossfight"
    var backup = false          // second alarm ten minutes later
}

struct AppState: Codable {
    var onboarded = false
    var profile = Profile()
    var phaseIndex = 0
    var sessionInPhase = 0
    var newGamePlus = 0
    var difficulty = 1.0
    var xp = 0
    var sessions: [Session] = []
    var measures: [Measure] = []
    var photos: [Photo] = []
    var days: [String: DayLog] = [:]
    var weights: [String: Double] = [:]
    var bump: Set<String> = []
    var slots: [String: SlotSetting] = AppState.defaultSlots
    var alarms: [AlarmSetting] = []
    var contentURL = ""
    var lastContentCheck: Date?
    var voice = true
    var learned: Set<String> = []
    var saved: Set<String> = []
    var notes: [String: String] = [:]
    var theme = "sunset"
    var length = 0              // minutes the person has today; 0 = as planned

    /// Fills in anything an older version didn't save yet, so updating the app never loses history.
    static func read(_ data: Data) -> AppState? {
        func object<T: Encodable>(_ v: T) -> [String: Any] { ((try? JSONEncoder().encode(v)).flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:] }
        guard let old = try? JSONSerialization.jsonObject(with: data) as? [String: Any], old["onboarded"] != nil else { return nil }
        var all = object(AppState()).merging(old) { $1 }
        all["profile"] = object(Profile()).merging(old["profile"] as? [String: Any] ?? [:]) { $1 }
        all["slots"] = object(AppState.defaultSlots).merging(old["slots"] as? [String: Any] ?? [:]) { $1 }
        if let days = old["days"] as? [String: [String: Any]] { let d = object(DayLog()); all["days"] = days.mapValues { d.merging($0) { $1 } } }
        return (try? JSONSerialization.data(withJSONObject: all)).flatMap { try? JSONDecoder().decode(AppState.self, from: $0) }
    }

    static let defaultSlots: [String: SlotSetting] = [
        "wake": .init(hour: 7, minute: 15), "learn": .init(hour: 8, minute: 30), "water": .init(hour: 10, minute: 30), "lunch": .init(hour: 13, minute: 0),
        "move": .init(hour: 16, minute: 0), "workout": .init(hour: 18, minute: 15), "evening": .init(hour: 21, minute: 0),
        "sleep": .init(hour: 22, minute: 30)]
}
