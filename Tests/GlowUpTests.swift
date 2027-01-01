import XCTest
@testable import GlowUp

@MainActor
final class GlowUpTests: XCTestCase {
    let store = Store(demo: true)
    var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .init(identifier: "Asia/Kolkata")!; return c }

    func testBundledContentIsComplete() {
        XCTAssertTrue(store.content.isUsable)
        for p in store.program.phases { for w in p.workouts { for i in w.items { XCTAssertNotNil(store.library[i.ex], i.ex) } } }
        for e in store.program.exercises {
            XCTAssertNotNil(FigureView.poses[e.pose], e.id); XCTAssertEqual(e.cues.count, 2)
            if let l = e.low { XCTAssertEqual(store.library[l]?.unit, e.unit, "low-impact swap for \(e.id) must use the same unit") }
        }
        for p in FigureView.poses.values { XCTAssertTrue(p.frames.count > 1 && p.frames.allSatisfy { $0.count == 11 }) }
    }
    func testEveryWorkoutIsPlayableAndSensible() {
        for low in [false, true] { for p in store.program.phases { for w in p.workouts { for s in 0..<Engine.totalSessions(p, days: 3) {
            let steps = Engine.steps(for: w, phase: p, session: s, days: 3, difficulty: 1, lowImpact: low, library: store.library)
            XCTAssertTrue(steps.allSatisfy { $0.amount > 0 }); XCTAssertEqual(steps.map(\.id), Array(steps.indices))
            let m = Engine.minutes(steps); XCTAssertTrue((8...70).contains(m), "\(w.name) session \(s): \(m) min")
        } } } }
    }
    func testLowImpactHasNoJumping() {
        for p in store.program.phases { for w in p.workouts {
            let s = Engine.steps(for: w, phase: p, session: 0, days: 3, difficulty: 1, lowImpact: true, library: store.library)
            XCTAssertTrue(Set(s.map(\.exercise.id)).isDisjoint(with: ["jumpsquat", "burpee", "jack", "highknees", "skater"]), w.name)
        } }
    }
    func testDeckIsStableAndFair() {
        let p = store.program.phases[0], w = p.workouts[1]
        func make(_ s: Int) -> [Step] { Engine.steps(for: w, phase: p, session: s, days: 3, difficulty: 1, lowImpact: false, library: store.library) }
        XCTAssertEqual(make(1), make(1)); XCTAssertNotEqual(make(1), make(2))
        let cards = make(1).compactMap(\.card); XCTAssertEqual(cards.count, 12)
        XCTAssertEqual(Set(Dictionary(grouping: cards, by: \.suit).values.map(\.count)), [3])
    }
    func testProgressionThroughAllPhases() {
        let s = Store(demo: true); s.state = AppState(); s.state.onboarded = true
        let total = s.program.phases.reduce(0) { $0 + $1.weeks * 3 }
        for _ in 0..<(total - 1) { s.finish(s.nextWorkout, minutes: 20, rating: .good) }
        XCTAssertEqual(s.state.phaseIndex, 3)
        s.finish(s.nextWorkout, minutes: 20, rating: .good)
        XCTAssertEqual(s.state.newGamePlus, 1); XCTAssertEqual(s.state.phaseIndex, 2); XCTAssertEqual(s.state.sessionInPhase, 0)
    }
    func testNotificationsFitTheSystemLimit() {
        let r = Engine.reminders(store.state, store.content, seed: 5)
        XCTAssertEqual(r.count, 56); XCTAssertLessThanOrEqual(r.count + 3 + 1 + 1, 64, "comebacks, promise and timer also need room")
        XCTAssertEqual(Set(r.map(\.id)).count, 56)
        XCTAssertEqual(Set(r.filter { $0.slot == .water }.map(\.body)).count, 7, "a different line each day")
        for t in Tone.allCases { var s = store.state; s.profile.tones = [t]
            let ok = Set(store.content.lines["water"]!.filter { $0.tone == t.rawValue }.map(\.text))
            XCTAssertTrue(Engine.reminders(s, store.content, seed: 1).filter { $0.slot == .water }.allSatisfy { ok.contains($0.body) }) }
    }
    func testPickedLengthIsRespected() {
        for p in store.program.phases { for w in p.workouts { for t in [15, 25, 40] {
            let steps = Engine.fit(t) { Engine.steps(for: w, phase: p, session: 0, days: 3, difficulty: 1, lowImpact: false, library: store.library, volume: $0) }
            XCTAssertLessThanOrEqual(abs(Engine.minutes(steps) - t), 6, "\(w.name) for \(t) min gave \(Engine.minutes(steps))")
        } } }
    }
    func testEquipmentUpgradesArriveInTheVTaperPhase() {
        func ids(_ phase: Int, _ gear: Set<String>) -> Set<String> {
            let p = store.program.phases[phase]
            return Set(p.workouts.flatMap { Engine.steps(for: $0, phase: p, session: 0, days: 3, difficulty: 1, lowImpact: false, library: store.library, upgrades: store.program.upgrades, gear: gear) }.map(\.exercise.id))
        }
        XCTAssertTrue(ids(2, ["pullup", "barbell"]).isSuperset(of: ["pullup", "bbrow", "bbrdl", "bbfloor", "bbcurl"]))
        XCTAssertTrue(ids(2, []).isDisjoint(with: ["pullup", "bbrow"])); XCTAssertFalse(ids(1, ["barbell"]).contains("bbrow"))
    }
    func testWeeklyReview() {
        var s = AppState(); let now = Date.now
        XCTAssertEqual(Engine.review(s, now: now).workouts, 0)
        s.sessions = (0..<3).map { Session(date: now.addingTimeInterval(Double(-$0) * 86400), workoutID: "", name: "", minutes: 20, rating: .good) } + [Session(date: now.addingTimeInterval(-9 * 86400), workoutID: "", name: "", minutes: 99, rating: .good)]
        s.measures = [Measure(date: now.addingTimeInterval(-10 * 86400), weight: 80), Measure(date: now, weight: 79.5)]
        let r = Engine.review(s, now: now); XCTAssertEqual(r.workouts, 3); XCTAssertEqual(r.minutes, 60); XCTAssertEqual(r.weight ?? 0, -0.5, accuracy: 0.001); XCTAssertFalse(r.win.isEmpty || r.tweak.isEmpty)
    }
    func testOldSavesStillOpen() throws {
        var j = try JSONSerialization.jsonObject(with: JSONEncoder().encode(store.state)) as! [String: Any]
        for k in ["notes", "length", "saved"] { j[k] = nil }
        var p = j["profile"] as! [String: Any]; p["gear"] = nil; j["profile"] = p
        let s = AppState.read(try JSONSerialization.data(withJSONObject: j)); XCTAssertEqual(s?.sessions.count, store.state.sessions.count); XCTAssertEqual(s?.profile.name, "JP")
        XCTAssertNil(AppState.read(Data("{}".utf8)))
    }
    func testLessonsDoNotRepeatUntilAllSeen() {
        let all = store.content.lessons; XCTAssertGreaterThan(all.count, 80)
        var recent: [String] = [], topics: [String] = []
        for _ in all { let l = Engine.lesson(all, learned: [], recent: recent, today: nil)!; XCTAssertFalse(recent.contains(l.id)); recent.append(l.id); topics.append(l.topic) }
        XCTAssertNotNil(Engine.lesson(all, learned: Set(recent), recent: recent, today: nil), "still teaches after the last one")
        XCTAssertEqual(Engine.lesson(all, learned: [recent[4]], recent: recent, today: recent[4])?.id, recent[4], "today's lesson stays put")
        XCTAssertTrue(zip(topics, topics.dropFirst()).prefix(40).allSatisfy { $0 != $1 })
    }
    func testNewDayBringsNewLesson() {
        let s = Store(demo: true); s.pinLesson(); let first = s.today.lesson!
        s.state.days = ["2020-01-01": s.today]     // yesterday's pinned lesson, not even completed
        s.pinLesson(); XCTAssertNotEqual(s.today.lesson, first)
    }
    func testCompletingALesson() {
        let s = Store(demo: true), id = s.lesson!.id, xp = s.state.xp
        s.promiseLesson(); XCTAssertTrue(s.today.promised); s.completeLesson(); s.completeLesson()
        XCTAssertEqual(s.lesson?.id, id); XCTAssertEqual(s.state.xp, xp + 20); XCTAssertEqual(s.learnStreak, 1)
    }
    func testFeedParsing() {
        let xml = """
        <rss><channel><title>Site</title><item><title>A &amp; B</title><link>https://x.org/1</link><pubDate>Mon, 28 Dec 2026 10:23:23 EST</pubDate></item>
        <item><title>Bad link</title><link>javascript:1</link></item></channel></rss>
        """
        let h = RSS.parse(Data(xml.utf8), topic: "T"); XCTAssertEqual(h.map(\.title), ["A & B"]); XCTAssertNotNil(h.first?.date)
        XCTAssertTrue(RSS.parse(Data("junk".utf8), topic: "T").isEmpty)
        let b = FeedLoader.parseBooks(Data(#"{"docs":[{"key":"/works/1","title":"T","author_name":["A"],"first_publish_year":2026},{"key":"/works/2","title":"No author"}]}"#.utf8))
        XCTAssertEqual(b.map(\.author), ["A"]); XCTAssertTrue(FeedLoader.parseBooks(Data()).isEmpty)
    }
    func testThemesAreCompleteAndSwitch() {
        XCTAssertEqual(Set(Palette.all.map(\.id)).count, Palette.all.count); XCTAssertTrue(Palette.all.allSatisfy { $0.skies.count == 4 })
        XCTAssertEqual(Palette.all[0].sky(hour: 4), Palette.all[0].skies[3]); XCTAssertEqual(Palette.all[0].sky(hour: 12), Palette.all[0].skies[1])
        let s = Store(demo: true); s.setTheme("holi"); XCTAssertEqual(Theme.p.id, "holi"); XCTAssertEqual(s.snapshot.theme, "holi"); s.setTheme("sunset")
    }
    func testSideQuestsAreShortAndLeaveThePlanAlone() {
        let s = Store(demo: true), before = s.state.sessionInPhase; s.state.length = 40
        for w in s.program.extras { XCTAssertLessThanOrEqual(Engine.minutes(s.steps(w)), 16, w.name) }
        s.finish(s.program.extras[0], minutes: 5, rating: .good); XCTAssertEqual(s.state.sessionInPhase, before)
    }
    func testNothingGoesOnlineWithoutAnAddressOrHttps() async {
        for a in ["", "http://x.org/a.json", "file:///etc/hosts"] { let p = await FeedLoader.contentPack(a); XCTAssertFalse(p.reached) }
    }
    func testStreak() {
        let now = cal.date(from: DateComponents(year: 2027, month: 1, day: 13, hour: 12))!
        func at(_ d: Int) -> Session { Session(date: cal.date(byAdding: .day, value: -d, to: now)!, workoutID: "", name: "", minutes: 1, rating: .good) }
        XCTAssertEqual(Engine.streak([], target: 3, now: now, cal), 0)
        XCTAssertEqual(Engine.streak([at(7), at(8), at(9)], target: 3, now: now, cal), 1, "an unfinished current week keeps the streak")
        XCTAssertEqual(Engine.streak([at(0), at(1), at(2), at(7), at(8), at(9)], target: 3, now: now, cal), 2)
        XCTAssertEqual(Engine.streak([at(14), at(15), at(16)], target: 3, now: now, cal), 0)
    }
    func testFoodTargetsAreSafe() {
        var p = Profile(); p.weightKg = 80; p.heightCm = 175; p.age = 30; p.goal = .lean
        let bmr: Double = 1748.75      // Mifflin-St Jeor by hand: 800 + 1093.75 - 150 + 5
        XCTAssertGreaterThanOrEqual(Double(Engine.targets(p)!.kcal), bmr - 25); XCTAssertEqual(Engine.targets(p)!.protein, 130)
        p.weightKg = 50; let light = Engine.targets(p)!; p.goal = .recomp
        XCTAssertEqual(light, Engine.targets(p)!, "no deficit when already light")
        p.age = 16; XCTAssertNil(Engine.targets(p)); p.age = 30; p.hideNumbers = true; XCTAssertNil(Engine.targets(p))
    }
    func testPlateRespectsFoodChoice() {
        for d in 0..<40 { XCTAssertTrue(Engine.plate(store.content.meals, foods: ["veg"], day: d, swaps: 0).allSatisfy { $0.kind == "veg" })
            XCTAssertEqual(Engine.plate(store.content.meals, foods: ["chicken"], day: d, swaps: d).count, 4) }
    }
    func testBadContentIsRejectedAndStateRoundTrips() throws {
        let v = store.content.version
        XCTAssertThrowsError(try store.install(Data("{\"schema\":1}".utf8))); XCTAssertEqual(store.content.version, v)
        let d = try JSONEncoder().encode(store.state); XCTAssertEqual(try JSONDecoder().decode(AppState.self, from: d).sessions.count, store.state.sessions.count)
        XCTAssertFalse(store.restore(Data("nope".utf8)))
    }
}
