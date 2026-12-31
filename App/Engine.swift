import Foundation

struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    init(_ seed: Int) { state = UInt64(bitPattern: Int64(seed)) &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> UInt64 { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state &* 0x2545F4914F6CDD1D }
}

struct Card: Hashable { let suit: String; let rank: String }
struct Step: Identifiable, Hashable {
    enum Kind { case work, rest }
    let id: Int
    let kind: Kind
    let exercise: Exercise          // on a rest step: the move coming next
    let amount: Int                 // reps or seconds
    let label: String
    var card: Card? = nil
    var isTimed: Bool { kind == .rest || exercise.isTimed }
}

/// Pure logic: no UI, no clock, no storage. This is what the unit tests cover.
enum Engine {
    static func totalSessions(_ phase: Phase, days: Int) -> Int { phase.weeks * max(1, days) }
    static func week(_ session: Int, days: Int) -> Int { session / max(1, days) }          // 0-based
    static func isDeload(_ phase: Phase, session: Int, days: Int) -> Bool { week(session, days: days) >= phase.weeks - 1 }

    static func scaled(_ amount: Int, timed: Bool, by factor: Double) -> Int {
        let v = Double(amount) * factor
        return timed ? max(10, Int((v / 5).rounded()) * 5) : max(3, Int(v.rounded()))
    }

    static func steps(for w: Workout, phase: Phase, session: Int, days: Int, difficulty: Double, lowImpact: Bool, library: [String: Exercise],
                      upgrades: [Upgrade] = [], gear: Set<String> = [], volume: Double = 1) -> [Step] {
        let deload = isDeload(phase, session: session, days: days)
        let factor = difficulty * (deload ? 0.65 : 1 + 0.08 * Double(week(session, days: days)))
        func upgrade(_ id: String) -> Upgrade? {
            guard ["vtaper", "final"].contains(phase.id) else { return nil }
            return upgrades.first { $0.ex == id && gear.contains($0.needs) }
        }
        func times(_ n: Int, atLeast: Int = 1) -> Int { max(atLeast, Int((Double(n) * volume).rounded())) }
        let rounds = times(w.rounds, atLeast: w.format == .deck ? 4 : w.format == .ladder ? 2 : 1)
        func find(_ id: String) -> Exercise? {
            guard let e = library[upgrade(id)?.to ?? id] else { return nil }
            if lowImpact, let l = e.low, let alt = library[l] { return alt }
            return e
        }
        var out: [Step] = []
        func add(_ kind: Step.Kind, _ e: Exercise, _ n: Int, _ label: String, _ card: Card? = nil) {
            out.append(Step(id: out.count, kind: kind, exercise: e, amount: n, label: label, card: card))
        }
        for (id, n) in [("march", 40), ("inchworm", 5), ("squat", 10)] { if let e = find(id) { add(.work, e, n, "Warm-up") } }

        switch w.format {
        case .sets:
            for item in w.items {
                guard let e = find(item.ex) else { continue }
                let sets = times(deload ? max(2, item.sets - 1) : item.sets)
                // Loaded lifts progress by weight, not by piling on reps.
                let n = upgrade(item.ex)?.amount ?? (e.db > 0 ? item.amount : scaled(item.amount, timed: e.isTimed, by: factor))
                for s in 1...sets { add(.rest, e, item.rest, "Next: \(e.name)"); add(.work, e, n, "Set \(s) of \(sets)") }
            }
        case .circuit, .boss:
            for round in 1...rounds {
                for item in w.items {
                    guard let e = find(item.ex) else { continue }
                    add(.rest, e, item.rest, "Next: \(e.name)")
                    add(.work, e, scaled(item.amount, timed: e.isTimed, by: factor), "Round \(round) of \(rounds)")
                }
            }
        case .ladder:
            let up = (1...rounds).map { $0 * 2 }
            let floors = up + up.dropLast().reversed()
            for (i, f) in floors.enumerated() {
                for item in w.items {
                    guard let e = find(item.ex) else { continue }
                    add(.rest, e, item.rest, "Next: \(e.name)")
                    add(.work, e, e.isTimed ? f * 5 : max(2, Int((Double(f) * min(factor, 1.5)).rounded())), "Floor \(i + 1) of \(floors.count)")
                }
            }
        case .deck:
            var rng = SeededRandom(session &* 7919 &+ w.id.unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) })
            let suits = ["suit.spade.fill", "suit.heart.fill", "suit.diamond.fill", "suit.club.fill"]
            var bag: [Int] = []
            for c in 1...rounds {
                if bag.isEmpty { bag = Array(w.items.indices).shuffled(using: &rng) }   // every suit turns up equally
                let s = bag.removeFirst()
                guard let e = find(w.items[s].ex) else { continue }
                let rank = Int.random(in: 6...13, using: &rng)
                let names = [11: "J", 12: "Q", 13: "K"]
                add(.rest, e, w.items[s].rest, "Shuffling")
                add(.work, e, scaled(rank, timed: false, by: min(factor, 1.4)), "Card \(c) of \(rounds)", Card(suit: suits[s % 4], rank: names[rank] ?? "\(rank)"))
            }
        }
        for (id, n) in [("childpose", 40)] { if let e = find(id) { add(.work, e, n, "Cool-down") } }
        return out
    }

    /// Trims or adds sets and rounds until the workout is as close as possible to the time available.
    static func fit(_ target: Int, _ build: (Double) -> [Step]) -> [Step] {
        guard target > 0 else { return build(1) }
        return [0.25, 0.34, 0.5, 0.67, 0.84, 1, 1.25, 1.5, 1.75, 2, 2.5, 3, 4].map(build).min { abs(minutes($0) - target) < abs(minutes($1) - target) } ?? build(1)
    }

    static func minutes(_ steps: [Step]) -> Int {
        let s = steps.reduce(0) { $0 + ($1.isTimed ? $1.amount : $1.amount * 3 * ($1.exercise.perSide ? 2 : 1)) + ($1.kind == .work ? 4 : 0) }
        return max(1, Int((Double(s) / 60).rounded()))
    }

    // MARK: Progress

    static func dayKey(_ d: Date, _ cal: Calendar = .current) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func sessionsThisWeek(_ s: [Session], now: Date, _ cal: Calendar = .current) -> Int {
        s.filter { cal.isDate($0.date, equalTo: now, toGranularity: .weekOfYear) }.count
    }
    /// Weekly streak, so rest days never break it. The current week counts once its target is met.
    static func streak(_ s: [Session], target: Int, now: Date, _ cal: Calendar = .current) -> Int {
        var n = 0, d = now
        if sessionsThisWeek(s, now: d, cal) >= target { n += 1 }
        while let p = cal.date(byAdding: .weekOfYear, value: -1, to: d), n < 520 {
            d = p
            guard sessionsThisWeek(s, now: d, cal) >= target else { break }
            n += 1
        }
        return n
    }
    static func level(_ xp: Int) -> (n: Int, title: String, progress: Double) {
        let n = Int((Double(xp) / 100).squareRoot()) + 1
        let lo = 100 * (n - 1) * (n - 1), hi = 100 * n * n
        let titles = ["NPC", "Side Character", "Supporting Role", "Main Character", "Plot Twist", "Anti-Hero", "Season Finale", "Franchise Lead", "Final Boss"]
        return (n, titles[min(n - 1, titles.count - 1)], Double(xp - lo) / Double(hi - lo))
    }
    static func adjust(_ d: Double, _ r: Rating) -> Double {
        min(1.6, max(0.6, d + (r == .easy ? 0.08 : r == .brutal ? -0.08 : 0)))
    }

    // MARK: Weekly review

    struct Review: Equatable { var workouts = 0, target = 0, minutes = 0, lessons = 0, water = 0.0, protein = 0, steps = 0; var weight: Double?; var win = "", tweak = "" }
    /// The last seven days, today included. One win and one change, because three changes is none.
    static func review(_ s: AppState, now: Date, _ cal: Calendar = .current) -> Review {
        let days = (0..<7).compactMap { cal.date(byAdding: .day, value: -$0, to: now) }, start = cal.startOfDay(for: days.last ?? now)
        let logs = days.compactMap { s.days[dayKey($0, cal)] }, done = s.sessions.filter { $0.date >= start && $0.date <= now }
        var r = Review(); r.target = s.profile.daysPerWeek; r.workouts = done.count; r.minutes = done.reduce(0) { $0 + $1.minutes }
        r.lessons = logs.filter(\.lessonDone).count; r.water = Double(logs.reduce(0) { $0 + $1.water }) / 7
        let ate = logs.filter { $0.protein > 0 }; r.protein = ate.isEmpty ? 0 : ate.reduce(0) { $0 + $1.protein } / ate.count
        let walked = logs.filter { $0.steps > 0 }; r.steps = walked.isEmpty ? 0 : walked.reduce(0) { $0 + $1.steps } / walked.count
        let w = s.measures.filter { $0.date <= now }.compactMap { m in m.weight.map { (m.date, $0) } }.sorted { $0.0 < $1.0 }
        if let last = w.last, last.0 >= start, let before = w.last(where: { $0.0 < start }) { r.weight = last.1 - before.1 }
        let brutal = done.filter { $0.rating == .brutal }.count
        r.win = r.workouts >= r.target ? "You hit your workout target. That's the one that matters most."
            : r.lessons >= 4 ? "You learned something on \(r.lessons) days." : r.water >= 6 ? "Your water habit is solid."
            : r.workouts > 0 ? "You trained \(r.workouts) time\(r.workouts == 1 ? "" : "s"). That beats zero every week." : "You opened this. Weeks like this one are where comebacks start."
        r.tweak = r.workouts == 0 ? "Pick the 15-minute length and do one workout on Monday. Only one."
            : r.workouts < r.target ? "Set your workout alarm for a time that worked this week, and use 15 minutes on busy days."
            : brutal >= 2 ? "Two or more felt brutal. Sleep more or choose a shorter length once." : r.water < 5 ? "Keep a filled bottle where you work."
            : r.lessons < 3 ? "Read the daily lesson with your morning tea." : "Keep everything the same. Boring weeks build the V."
        return r
    }

    // MARK: Food

    struct Targets: Equatable { let kcal: Int; let protein: Int }
    static func bmi(_ p: Profile) -> Double { p.weightKg / pow(p.heightCm / 100, 2) }
    /// Mifflin-St Jeor times a light-activity factor. Nil when targets are not appropriate.
    static func targets(_ p: Profile) -> Targets? {
        guard p.age >= 18, !p.hideNumbers else { return nil }
        let bmr = 10 * p.weightKg + 6.25 * p.heightCm - 5 * Double(p.age) + (p.sex == .male ? 5 : -161)
        let burn = bmr * 1.45
        let adj: Double = p.goal == .build ? 1.08 : (p.goal == .lean && bmi(p) >= 20 ? 0.85 : 1)
        let kcal = max(burn * adj, bmr, p.sex == .male ? 1500 : 1300)
        let refWeight = min(p.weightKg, 27 * pow(p.heightCm / 100, 2))
        return Targets(kcal: Int((kcal / 50).rounded()) * 50, protein: Int((refWeight * 1.6 / 5).rounded()) * 5)
    }
    static func plate(_ meals: [Meal], foods: Set<String>, day: Int, swaps: Int) -> [Meal] {
        MealSlot.allCases.enumerated().compactMap { i, slot in
            let pool = meals.filter { $0.slot == slot.rawValue && (foods.contains($0.kind) || foods.isEmpty && $0.kind == "veg") }
            let use = pool.isEmpty ? meals.filter { $0.slot == slot.rawValue && $0.kind == "veg" } : pool
            return use.isEmpty ? nil : use[(day * 3 + i + swaps) % use.count]
        }
    }

    // MARK: Lessons

    /// The day's lesson stays put once chosen. Unseen ones come first; topics alternate so two similar days are rare.
    static func lesson(_ all: [Lesson], learned: Set<String>, recent: [String], today: String?) -> Lesson? {
        if let t = today, let l = all.first(where: { $0.id == t }) { return l }
        let shown = Set(recent)
        var pool = all.filter { !learned.contains($0.id) && !shown.contains($0.id) }
        if pool.isEmpty { pool = all.filter { !recent.suffix(all.count / 2).contains($0.id) } }
        let lastTopics = Set(recent.suffix(3).compactMap { id in all.first { $0.id == id }?.topic })
        var rng = SeededRandom(recent.count + 17)
        return (pool.filter { !lastTopics.contains($0.topic) }.randomElement(using: &rng)) ?? pool.first ?? all.first
    }

    // MARK: Lines

    static func lines(_ c: Content, _ key: String, tones: Set<Tone>, count: Int, seed: Int) -> [String] {
        let all = c.lines[key] ?? []
        let liked = all.filter { l in tones.contains { $0.rawValue == l.tone } }
        var rng = SeededRandom(seed)
        let pool = (liked.isEmpty ? all : liked).map(\.text).shuffled(using: &rng)
        guard !pool.isEmpty else { return Array(repeating: "Time to move.", count: count) }
        return (0..<count).map { pool[$0 % pool.count] }
    }

    struct Reminder: Equatable { let id: String; let slot: Slot; let weekday, hour, minute: Int; let body: String }
    /// Seven different lines per slot, one per weekday, each repeating weekly. Works forever with no network.
    /// iOS keeps at most 64 pending notifications per app: 8 slots x 7 days = 56, plus 5 one-off ones.
    static func reminders(_ s: AppState, _ c: Content, seed: Int) -> [Reminder] {
        Slot.allCases.enumerated().flatMap { i, slot -> [Reminder] in
            guard let t = s.slots[slot.rawValue], t.on else { return [] }
            let texts = lines(c, slot.rawValue, tones: s.profile.tones, count: 7, seed: seed + i * 101)
            return (1...7).map { Reminder(id: "slot-\(slot.rawValue)-\($0)", slot: slot, weekday: $0, hour: t.hour, minute: t.minute,
                                           body: slot == .evening && $0 == 1 ? "Your weekly review is ready. One win, one change." : texts[$0 - 1]) }
        }
    }
}
