import SwiftUI
import AVFoundation

@MainActor
final class Coach {
    private let voice = AVSpeechSynthesizer()
    func say(_ s: String, on: Bool) {
        guard on else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt, options: [.mixWithOthers, .duckOthers])
        voice.stopSpeaking(at: .immediate)
        voice.speak(AVSpeechUtterance(string: s))
    }
    func stop() { voice.stopSpeaking(at: .immediate); try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
}

struct PlayerView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let workout: Workout
    @State private var steps: [Step]            // fixed for this session, even if the plan moves on when it ends
    @State private var i = 0
    @State private var ends: Date?          // running timer
    @State private var left: Double = 0     // seconds left while paused
    @State private var started = Date.now
    @State private var confirmQuit = false
    @State private var coach = Coach()
    @State private var spoke = 0
    init(workout: Workout, steps: [Step]) { self.workout = workout; _steps = State(initialValue: steps) }

    private var step: Step { steps[i] }
    private var done: Bool { i >= steps.count }
    private var paused: Bool { step.isTimed && ends == nil }

    var body: some View {
        Group { if done { FinishView(workout: workout, minutes: max(1, Int(Date.now.timeIntervalSince(started) / 60))) { dismiss() } } else { active } }
            .background { if done { Theme.backdrop } else { stage } }
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true; if CommandLine.arguments.contains("-finish") { i = steps.count } else { enter() } }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; Reminders.cancelTimer(); coach.stop() }
            .onChange(of: scene) { _, s in
                if s == .background, !done, let e = ends { Reminders.timerDone(in: e.timeIntervalSinceNow, body: step.kind == .rest ? "Rest is over. \(step.exercise.name) next." : "\(step.exercise.name) done.") }
                if s == .active { Reminders.cancelTimer() }
            }
            .preferredColorScheme(done && Theme.p.light ? .light : .dark)     // keeps the clock readable on the dark stage
            .sensoryFeedback(.impact(weight: .heavy), trigger: i)
    }
    /// The colour drains from the screen as time runs out, so you can read the timer from across the room.
    private var stage: some View {
        let rest = step.kind == .rest
        let base = rest ? Theme.mint : Theme.coral, hue = [base.mix(with: Theme.night, by: rest ? 0.58 : 0.42), base.mix(with: Theme.night, by: 0.78)]
        return ZStack(alignment: .bottom) {
            Theme.night
            if step.isTimed {
                TimelineView(.animation(minimumInterval: Theme.frame * 1.5, paused: paused)) { t in
                    let f = max(0, min(1, (ends.map { $0.timeIntervalSince(t.date) } ?? left) / Double(max(1, step.amount))))
                    LinearGradient(colors: hue, startPoint: .top, endPoint: .bottom).mask { Wave(level: f * 0.97, phase: reduceMotion ? 0 : t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000) * 1.6) }
                }
            } else { LinearGradient(colors: hue.reversed(), startPoint: .top, endPoint: .bottom) }
        }.ignoresSafeArea().accessibilityHidden(true)
    }
    private var active: some View {
        VStack(spacing: 14) {
            HStack {
                Button("End workout", systemImage: "xmark") { confirmQuit = true }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                Spacer()
                Text(step.label).font(.headline).foregroundStyle(Theme.stageText.opacity(0.88)).lineLimit(1)
                Spacer()
                Button(store.state.voice ? "Mute coach" : "Unmute coach", systemImage: store.state.voice ? "speaker.wave.2.fill" : "speaker.slash.fill") { store.state.voice.toggle(); if !store.state.voice { coach.stop() } }
                    .labelStyle(.iconOnly).frame(width: 44, height: 44)
            }.foregroundStyle(Theme.stageText)
            bar
            FigureView(pose: step.exercise.pose, paused: paused, outlined: true, onStage: true).frame(maxHeight: .infinity).opacity(step.kind == .rest ? 0.55 : 1)
            if let c = step.card, step.kind == .work {
                HStack(spacing: 6) { Text(c.rank); Image(systemName: c.suit) }.font(.loud(.title2)).foregroundStyle(c.suit.contains("heart") || c.suit.contains("diamond") ? Color(red: 0.8, green: 0.1, blue: 0.1) : Theme.night)
                    .padding(.horizontal, 20).padding(.vertical, 12).background(Theme.stageText, in: .rect(cornerRadius: 14)).rotationEffect(.degrees(-4))
            }
            VStack(spacing: 6) {
                Text(step.kind == .rest ? "Rest" : step.exercise.name).font(.loud(.title2)).foregroundStyle(Theme.stageText).multilineTextAlignment(.center)
                amount
                Text(step.kind == .rest ? "Next: \(step.exercise.name)" : step.exercise.cues[i % 2]).foregroundStyle(Theme.stageText.opacity(0.88)).multilineTextAlignment(.center)
            }
            if step.exercise.db > 0 { weight }
            controls
        }
        .padding(.horizontal, 20).padding(.bottom, 12).dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .confirmationDialog("End this workout?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("End without saving", role: .destructive) { dismiss() }
            if i * 2 >= steps.count { Button("Save what I did") { i = steps.count } }
        } message: { Text("It won't count unless you've done at least half.") }
    }
    @ViewBuilder private var bar: some View {
        let f = Double(i) / Double(steps.count)
        if workout.format == .boss {
            VStack(spacing: 5) {
                HStack { Text(workout.boss).font(.subheadline.weight(.heavy)); Spacer(); Text("\(Int((1 - f) * 100)) HP").font(.subheadline.monospacedDigit()) }.foregroundStyle(Theme.stageText)
                ProgressView(value: 1 - f).tint(Theme.coral).scaleEffect(y: 2)
            }.animation(.snappy, value: i)
        } else { ProgressView(value: f).tint(Theme.mango).animation(.snappy, value: i).accessibilityLabel("Workout progress") }
    }
    @ViewBuilder private var amount: some View {
        if step.isTimed {
            TimelineView(.periodic(from: .now, by: 0.25)) { t in
                let s = max(0, ends.map { $0.timeIntervalSince(t.date) } ?? left), n = Int(s.rounded(.up))
                Text("\(n / 60):\(String(format: "%02d", n % 60))").font(.system(size: 96, weight: .black).width(.expanded).monospacedDigit()).foregroundStyle(.white).minimumScaleFactor(0.5)
                    .onChange(of: n) { _, v in tick(v) }
            }
        } else {
            Text("\(step.amount)" + (step.exercise.perSide ? " each side" : " reps")).font(.system(size: step.exercise.perSide ? 46 : 76, weight: .black).width(.expanded)).foregroundStyle(.white).minimumScaleFactor(0.5).lineLimit(1)
        }
    }
    private var weight: some View {
        let id = step.exercise.id, w = store.state.weights[id] ?? 5
        return VStack(spacing: 4) {
            Stepper(value: Binding(get: { w }, set: { store.state.weights[id] = $0 }), in: 0.5...80, step: 0.5) {
                Text(String(format: "%.1f kg", w) + (step.exercise.db == 2 ? " each hand" : "")).font(.headline).foregroundStyle(Theme.stageText)
            }
            if store.state.bump.contains(id) { Text("Felt easy last time. Try the next weight up.").font(.footnote).foregroundStyle(Theme.mint).frame(maxWidth: .infinity, alignment: .leading) }
        }.padding(14).background(Theme.night.opacity(0.6), in: .rect(cornerRadius: 16))
    }
    private var controls: some View {
        HStack(spacing: 12) {
            Button("Previous", systemImage: "backward.fill") { if i > 0 { i -= 1; enter() } }.disabled(i == 0)
            if step.isTimed {
                Button(paused ? "Resume" : "Pause") { if let e = ends { left = max(0, e.timeIntervalSinceNow); ends = nil } else { ends = .now.addingTimeInterval(left) } }.buttonStyle(BigButton(fill: step.kind == .rest ? Theme.mint : Theme.mango))
            } else { Button("Done") { next() }.buttonStyle(BigButton()) }
            Button("Skip", systemImage: "forward.fill") { next() }
        }.labelStyle(.iconOnly).font(.title3).foregroundStyle(Theme.stageText)
    }
    private func next() { i += 1; if done { coach.say("Done. That was cinema.", on: store.state.voice); ends = nil } else { enter() } }
    private func enter() {
        guard !done else { return }
        spoke = 0
        if step.isTimed { left = Double(step.amount); ends = .now.addingTimeInterval(left) } else { ends = nil }
        if step.kind == .rest { coach.say("Rest. Next, \(step.exercise.name).", on: store.state.voice) }
        else { coach.say(step.exercise.isTimed ? "\(step.exercise.name). \(step.amount) seconds." : "\(step.amount) \(step.exercise.name).", on: store.state.voice) }
    }
    private func tick(_ n: Int) {
        guard ends != nil else { return }
        if n == 0 { next() } else if n <= 3, spoke != n { spoke = n; coach.say("\(n)", on: store.state.voice) }
    }
}

struct FinishView: View {
    @Environment(Store.self) private var store
    let workout: Workout
    let minutes: Int
    let close: () -> Void
    @State private var line = ""
    @State private var pop = false
    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            VShape().fill(LinearGradient(colors: [Theme.mango, Theme.coral], startPoint: .top, endPoint: .bottom)).frame(width: 230, height: 215).scaleEffect(pop ? 1 : 0.3)
            Text(workout.format == .boss ? "\(workout.boss) defeated" : "Workout done").font(.loud(.title)).foregroundStyle(Theme.cream).multilineTextAlignment(.center)
            Text(line).font(.title3).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Text("\(minutes) min, +100 aura").font(.headline).foregroundStyle(Theme.mango)
            Spacer()
            Text("How did it feel?").font(.headline).foregroundStyle(Theme.cream)
            HStack(spacing: 10) { ForEach(Rating.allCases, id: \.self) { r in
                Button(r.title) { store.finish(workout, minutes: minutes, rating: r); close() }.buttonStyle(BigButton(fill: r == .easy ? Theme.mint : r == .good ? Theme.mango : Theme.coral)) } }
            Text("This sets how hard the next one is.").font(.footnote).foregroundStyle(Theme.muted)
        }.padding(22).frame(maxWidth: .infinity, maxHeight: .infinity).overlay { VBurst() }.sensoryFeedback(.success, trigger: pop)
            .onAppear {
                line = Engine.lines(store.content, "done", tones: store.state.profile.tones, count: 1, seed: Int.random(in: 0...99999))[0]
                withAnimation(.spring(duration: 0.6, bounce: 0.5)) { pop = true }
            }
    }
}
