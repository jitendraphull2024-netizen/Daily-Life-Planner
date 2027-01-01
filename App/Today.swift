import SwiftUI

struct TodayView: View {
    @Environment(Store.self) private var store
    @State private var settings = false
    @State private var scrolled = false
    @State private var themes = false
    @State private var compact = false       // iPhone SE size: keep the start button above the tab bar
    private var line: String {
        let h = Calendar.current.component(.hour, from: .now), d = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        let key = store.trainedToday ? "done" : h < 11 ? "wake" : h < 15 ? "lunch" : h < 18 ? "move" : h < 21 ? "workout" : "evening"
        return Engine.lines(store.content, key, tones: store.state.profile.tones, count: 1, seed: d * 24 + h)[0]
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    hero
                    VStack(spacing: 14) {
                        HStack(spacing: 14) { WaterTile(); WeekTile() }.frame(minHeight: 188).fixedSize(horizontal: false, vertical: true)
                        if [1, 2].contains(Calendar.current.component(.weekday, from: .now)) {
                            NavigationLink { ReviewView() } label: { HStack { Label("Your weekly review is ready", systemImage: "calendar.badge.checkmark").font(.headline); Spacer(); Image(systemName: "chevron.right") }.foregroundStyle(Theme.plum).panel(Theme.mint) }.buttonStyle(Press())
                        }
                        lesson
                        challenge
                        if let e = store.saveError { Text(e).foregroundStyle(Theme.coral) }
                    }.padding(.horizontal, 16).padding(.bottom, 24)
                }
            }
            .scrollEdgeEffectHidden(!scrolled, for: .top)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 24 } action: { _, now in scrolled = now }
            .defaultScrollAnchor(demoAnchor)
            .ignoresSafeArea(edges: .top).background(Theme.plum)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Themes", systemImage: "paintpalette") { themes = true }
                    Button("Alarms and settings", systemImage: "alarm") { settings = true }
                }
            }
            .sheet(isPresented: $themes) { NavigationStack { ThemeGallery().toolbar { Button("Done") { themes = false } } } }
            .onGeometryChange(for: Bool.self) { $0.size.height < 620 } action: { compact = $0 }
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .sheet(isPresented: $settings) { SettingsView() }
            .onAppear { store.pinLesson() }
            .task { if CommandLine.arguments.contains("-settings") { try? await Task.sleep(for: .seconds(1)); settings = true }; if CommandLine.arguments.contains("-themes") { try? await Task.sleep(for: .seconds(1)); themes = true } }
        }
    }
    private var hero: some View {
        let w = store.nextWorkout, steps = store.steps(w)
        return VStack(alignment: .leading, spacing: 0) {
            Text(line).font(.title2.weight(.bold)).foregroundStyle(Theme.onSky).fixedSize(horizontal: false, vertical: true).lineLimit(compact ? 2 : 4).padding(.trailing, 104)
            HeroStage(pose: store.library[w.items[0].ex]?.pose ?? "squat", progress: store.phaseProgress)
                .containerRelativeFrame(.vertical) { h, _ in h < 620 ? max(150, h * 0.27) : min(400, h * 0.40) }.padding(.vertical, compact ? 6 : 14)
            VStack(alignment: .leading, spacing: 12) {
                Text(w.name).font(.system(size: compact ? 32 : 44, weight: .black).width(.expanded)).foregroundStyle(Theme.cream).lineLimit(2).minimumScaleFactor(0.55).fixedSize(horizontal: false, vertical: true)
                Text(store.trainedToday ? "Already trained today. Rest is part of the plan." : w.blurb).foregroundStyle(Theme.cream.opacity(0.85)).lineLimit(compact ? 1 : 4).fixedSize(horizontal: false, vertical: true)
                LengthPicker()
                Button { store.playing = w } label: { Label("\(store.trainedToday ? "Go again" : w.format == .boss ? "Fight" : "Start"), \(Engine.minutes(steps)) min", systemImage: w.format.icon) }.buttonStyle(BigButton())
            }
        }
        .padding(.horizontal, 20).padding(.top, 64).padding(.bottom, 26)
        .background {
            ZStack { SkyView(sky: Sky.at(), fades: true); SceneryView(palette: Theme.p) }.overlay { LinearGradient(stops: [.init(color: .clear, location: 0.42), .init(color: Theme.plum.opacity(0.72), location: 0.60), .init(color: Theme.plum, location: 0.88)], startPoint: .top, endPoint: .bottom) }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
    @ViewBuilder private var lesson: some View {
        if let l = store.lesson {
            Button { store.tab = "learn" } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Label(store.lessonDoneToday ? "Today's idea, done" : "Today's idea", systemImage: store.lessonDoneToday ? "checkmark.seal.fill" : "book.fill").font(.subheadline.weight(.bold)).foregroundStyle(Theme.plum.opacity(0.75))
                    Text(l.title).font(.system(.largeTitle, design: .serif, weight: .bold)).foregroundStyle(Theme.plum).multilineTextAlignment(.leading).minimumScaleFactor(0.7)
                    Text(l.source).font(.system(.body, design: .serif)).italic().foregroundStyle(Theme.plum.opacity(0.75)).multilineTextAlignment(.leading)
                }.panel(Theme.cream)
            }.buttonStyle(Press())
        }
    }
    private var challenge: some View {
        let d = store.drop
        return VStack(alignment: .leading, spacing: 12) {
            Text(d.title).font(.loud(.title3)).foregroundStyle(Theme.cream)
            Text(d.challenge).foregroundStyle(Theme.cream)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 20, maximum: 28), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(0..<d.target, id: \.self) { i in Circle().fill(i < store.challengeCount ? Theme.coral : Theme.line).aspectRatio(1, contentMode: .fit) }
            }.animation(.spring(duration: 0.4, bounce: 0.4), value: store.challengeCount).accessibilityHidden(true)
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
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Side quests").font(.loud(.title3)).foregroundStyle(Theme.cream)
                        Text("Short extras for odd moments. They earn aura and never touch your main plan.").foregroundStyle(Theme.muted)
                        ForEach(store.program.extras) { w in
                            NavigationLink { WorkoutDetail(workout: w) } label: {
                                HStack { Image(systemName: w.format.icon).frame(width: 28).foregroundStyle(Theme.coral); Text(w.name).foregroundStyle(Theme.cream); Spacer(); Text("\(Engine.minutes(store.steps(w))) min").foregroundStyle(Theme.muted) }.frame(minHeight: 44)
                            }.buttonStyle(.plain)
                        }
                    }.panel()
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
                    Text(p.tag).font(.subheadline).foregroundStyle(now ? Theme.cream.opacity(0.9) : Theme.muted)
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
                    HStack { Image(systemName: w.format.icon).frame(width: 28).foregroundStyle(now ? Theme.mango : Theme.coral); Text(w.name).foregroundStyle(Theme.cream); Spacer(); Image(systemName: "chevron.right").foregroundStyle(Theme.muted) }.frame(minHeight: 44)
                }.buttonStyle(.plain)
            }
        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background { if now { SkyView(sky: Sky.at()).overlay(Theme.plum.opacity(0.52)) } else { Theme.card.opacity(0.55) } }.clipShape(.rect(cornerRadius: 28))
    }
}
struct WorkoutDetail: View {
    @Environment(Store.self) private var store
    let workout: Workout
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(workout.blurb).foregroundStyle(Theme.muted)
                if !store.program.extras.contains(workout) { LengthPicker() }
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
