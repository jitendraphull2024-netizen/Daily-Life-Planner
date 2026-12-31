import SwiftUI

struct TodayView: View {
    @Environment(Store.self) private var store
    @State private var settings = false
    private var line: String {
        let h = Calendar.current.component(.hour, from: .now), d = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        let key = store.trainedToday ? "done" : h < 11 ? "wake" : h < 15 ? "lunch" : h < 18 ? "move" : h < 21 ? "workout" : "evening"
        return Engine.lines(store.content, key, tones: store.state.profile.tones, count: 1, seed: d * 24 + h)[0]
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(line).font(.title3.weight(.semibold)).foregroundStyle(Theme.cream).frame(maxWidth: .infinity, alignment: .leading)
                    mission
                    HStack(spacing: 12) { water; week }.fixedSize(horizontal: false, vertical: true)
                    if [1, 2].contains(Calendar.current.component(.weekday, from: .now)) {
                        NavigationLink { ReviewView() } label: { HStack { Label("Your weekly review is ready", systemImage: "calendar.badge.checkmark").font(.headline); Spacer(); Image(systemName: "chevron.right") }.foregroundStyle(Theme.plum).panel(Theme.mint) }.buttonStyle(.plain)
                    }
                    lesson
                    challenge
                    if let e = store.saveError { Text(e).foregroundStyle(Theme.coral) }
                }.padding(18)
            }
            .screen(store.state.profile.name.isEmpty ? "Today" : "Hey, \(store.state.profile.name)")
            .toolbar { Button("Alarms and settings", systemImage: "alarm") { settings = true } }
            .sheet(isPresented: $settings) { SettingsView() }
            .onAppear { store.pinLesson() }
        }
    }
    private var mission: some View {
        let w = store.nextWorkout, steps = store.steps(w)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(w.name).font(.loud(.title)).foregroundStyle(Theme.cream).minimumScaleFactor(0.7)
                    Text("\(w.format.title), about \(Engine.minutes(steps)) min").foregroundStyle(Theme.mango).font(.subheadline.weight(.semibold))
                }
                Spacer()
                VMeter(progress: store.phaseProgress).frame(width: 58, height: 58)
            }
            FigureView(pose: store.library[w.items[0].ex]?.pose ?? "squat").frame(height: 190)
            Text(w.blurb).foregroundStyle(Theme.muted)
            LengthPicker()
            Button(store.trainedToday ? "Go again anyway" : w.format == .boss ? "Fight the boss" : "Start workout") { store.playing = w }.buttonStyle(BigButton())
            if store.trainedToday { Text("Already trained today. Rest is part of the plan.").font(.footnote).foregroundStyle(Theme.mint) }
        }.panel()
    }
    private var water: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Water", systemImage: "drop.fill").font(.headline).foregroundStyle(Theme.cream)
            Text("\(store.today.water)/8").font(.loud(.title)).foregroundStyle(Theme.mint).contentTransition(.numericText())
            Spacer(minLength: 0)
            HStack {
                Button("Remove a glass", systemImage: "minus") { store.drink(-1) }.disabled(store.today.water == 0)
                Button("Add a glass", systemImage: "plus") { withAnimation { store.drink() } }
            }.labelStyle(.iconOnly).buttonStyle(.bordered).controlSize(.large)
        }.panel().sensoryFeedback(.increase, trigger: store.today.water)
    }
    private var week: some View {
        let n = Engine.sessionsThisWeek(store.state.sessions, now: .now), t = store.state.profile.daysPerWeek
        let s = Engine.streak(store.state.sessions, target: t, now: .now)
        return VStack(alignment: .leading, spacing: 10) {
            Label("This week", systemImage: "flame.fill").font(.headline).foregroundStyle(Theme.cream)
            Text("\(n)/\(t)").font(.loud(.title)).foregroundStyle(Theme.coral)
            Spacer(minLength: 0)
            Text(s > 0 ? "\(s)-week streak" : "Hit \(t) to start a streak").font(.subheadline).foregroundStyle(Theme.muted)
        }.panel()
    }
    @ViewBuilder private var lesson: some View {
        if let l = store.lesson {
            Button { store.tab = "learn" } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Label(store.lessonDoneToday ? "Today's idea, done" : "Today's idea", systemImage: store.lessonDoneToday ? "checkmark.seal.fill" : "book.fill").font(.subheadline.weight(.bold)).foregroundStyle(store.lessonDoneToday ? Theme.mint : Theme.mango)
                    Text(l.title).font(.loud(.title3)).foregroundStyle(Theme.cream).multilineTextAlignment(.leading)
                    Text(l.source).font(.subheadline).foregroundStyle(Theme.muted)
                }.panel()
            }.buttonStyle(.plain)
        }
    }
    private var challenge: some View {
        let d = store.drop
        return VStack(alignment: .leading, spacing: 12) {
            Text(d.title).font(.loud(.title3)).foregroundStyle(Theme.cream)
            Text(d.challenge).foregroundStyle(Theme.cream)
            ProgressView(value: min(1, Double(store.challengeCount) / Double(d.target))).tint(Theme.coral)
            HStack {
                Text("\(store.challengeCount) of \(d.target)").foregroundStyle(Theme.muted)
                Spacer()
                Button(store.today.challenge ? "Done today" : "Count today", systemImage: store.today.challenge ? "checkmark" : "plus") { var t = store.today; t.challenge.toggle(); store.today = t }
                    .buttonStyle(.bordered)
            }
            Text(d.note).font(.footnote).foregroundStyle(Theme.muted)
        }.panel()
    }
}
extension WorkoutFormat {
    var title: String { switch self { case .sets: "Strength sets"; case .circuit: "Endurance circuit"; case .boss: "Boss fight"; case .deck: "Card deck"; case .ladder: "Ladder" } }
    var icon: String { switch self { case .sets: "dumbbell.fill"; case .circuit: "arrow.triangle.2.circlepath"; case .boss: "shield.lefthalf.filled"; case .deck: "suit.spade.fill"; case .ladder: "stairs" } }
}

struct LengthPicker: View {
    @Environment(Store.self) private var store
    var body: some View {
        @Bindable var store = store
        Picker("Time you have today", selection: $store.state.length) { Text("15 min").tag(15); Text("25").tag(25); Text("40").tag(40); Text("As planned").tag(0) }.pickerStyle(.segmented)
    }
}

// MARK: Train

struct TrainView: View {
    @Environment(Store.self) private var store
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(store.program.phases.enumerated()), id: \.element.id) { i, p in phase(i, p) }
                    NavigationLink { MovesView() } label: { Label("All \(store.program.exercises.count) moves", systemImage: "figure.strengthtraining.functional").font(.headline).panel() }.buttonStyle(.plain)
                }.padding(18)
            }.screen("Train")
        }
    }
    private func phase(_ i: Int, _ p: Phase) -> some View {
        let now = i == store.state.phaseIndex
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                VMeter(progress: now ? store.phaseProgress : i < store.state.phaseIndex ? 1 : 0).frame(width: 40, height: 40)
                VStack(alignment: .leading) {
                    Text(p.name).font(.loud(.title3)).foregroundStyle(Theme.cream)
                    Text(p.tag).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            Text(p.goal).foregroundStyle(Theme.cream.opacity(0.85))
            if now {
                let d = store.state.profile.daysPerWeek
                Text("Week \(Engine.week(store.state.sessionInPhase, days: d) + 1) of \(p.weeks)" + (Engine.isDeload(p, session: store.state.sessionInPhase, days: d) ? ", easier on purpose" : ""))
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.mango)
            }
            if p.db && !store.state.profile.hasDumbbells { Text("No dumbbells? Use a loaded backpack or water bottles. One litre is one kilo.").font(.footnote).foregroundStyle(Theme.mint) }
            if p.id == "vtaper", !store.state.profile.gear.contains("pullup") { Text("Best next buy: a pull-up bar. Add it in settings and pull-ups join your back days.").font(.footnote).foregroundStyle(Theme.mint) }
            ForEach(p.workouts) { w in
                NavigationLink { WorkoutDetail(workout: w) } label: {
                    HStack { Image(systemName: w.format.icon).frame(width: 28).foregroundStyle(Theme.coral); Text(w.name).foregroundStyle(Theme.cream); Spacer(); Image(systemName: "chevron.right").foregroundStyle(Theme.muted) }.frame(minHeight: 44)
                }.buttonStyle(.plain)
            }
        }.panel(now ? Theme.card : Theme.card.opacity(0.55))
    }
}
struct WorkoutDetail: View {
    @Environment(Store.self) private var store
    let workout: Workout
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(workout.blurb).foregroundStyle(Theme.muted)
                LengthPicker()
                Button("Start, about \(Engine.minutes(store.steps(workout))) min") { store.playing = workout }.buttonStyle(BigButton())
                ForEach(Array(workout.items.enumerated()), id: \.offset) { _, i in if let e = store.library[i.ex] { NavigationLink { MoveDetail(move: e) } label: { MoveRow(move: e) }.buttonStyle(.plain) } }
            }.padding(18)
        }.screen(workout.name)
    }
}
struct MoveRow: View {
    let move: Exercise
    var body: some View {
        HStack(spacing: 14) {
            FigureView(pose: move.pose, still: true).frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 4) { Text(move.name).font(.headline).foregroundStyle(Theme.cream); Text(move.muscle).font(.subheadline).foregroundStyle(Theme.muted) }
            Spacer()
        }.padding(10).background(Theme.card, in: .rect(cornerRadius: 18))
    }
}
struct MovesView: View {
    @Environment(Store.self) private var store
    @State private var q = ""
    var body: some View {
        ScrollView {
            LazyVStack { ForEach(store.program.exercises.filter { q.isEmpty || ($0.name + $0.muscle).localizedCaseInsensitiveContains(q) }) { e in
                NavigationLink { MoveDetail(move: e) } label: { MoveRow(move: e) }.buttonStyle(.plain) } }.padding(18)
        }.searchable(text: $q, prompt: "Move or muscle").screen("Moves")
    }
}
struct MoveDetail: View {
    let move: Exercise
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FigureView(pose: move.pose).frame(height: 320).panel()
                Text(move.vibe).font(.title3.weight(.semibold)).foregroundStyle(Theme.mango)
                ForEach(move.cues, id: \.self) { Label($0, systemImage: "checkmark").foregroundStyle(Theme.cream) }
                Text("Trains: \(move.muscle)").foregroundStyle(Theme.muted)
                Text("Sharp or joint pain means stop. Muscle burn is fine.").font(.footnote).foregroundStyle(Theme.muted)
            }.padding(18)
        }.screen(move.name)
    }
}
