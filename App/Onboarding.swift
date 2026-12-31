import SwiftUI

struct OnboardingView: View {
    @Environment(Store.self) private var store
    @State private var page = 0
    @State private var p = Profile()
    @State private var wake = Calendar.current.date(from: DateComponents(hour: 6, minute: 30))!
    @State private var train = Calendar.current.date(from: DateComponents(hour: 18, minute: 30))!
    @State private var wantsAlarms = true
    @State private var health = false
    @State private var busy = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) { ForEach(0..<4, id: \.self) { i in Capsule().fill(i <= page ? Theme.mango : Theme.line).frame(height: 5) } }.padding(20)
                .accessibilityLabel("Step \(page + 1) of 4")
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    switch page { case 0: intro; case 1: about; case 2: training; default: schedule }
                }.padding(.horizontal, 22).padding(.bottom, 24)
            }.scrollDismissesKeyboard(.interactively)
            HStack(spacing: 12) {
                if page > 0 { Button("Back") { page -= 1 }.font(.headline).foregroundStyle(Theme.cream).frame(width: 84, height: 56) }
                Button(page == 0 ? "Start my arc" : page < 3 ? "Next" : "Lock it in") { if page < 3 { withAnimation { page += 1 } } else { finish() } }
                    .buttonStyle(BigButton()).disabled(busy)
            }.padding(20)
        }.background(Theme.backdrop)
    }
    private func title(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(a).font(.loud(.largeTitle)).foregroundStyle(Theme.cream); Text(b).foregroundStyle(Theme.muted) }
    }
    private func label(_ s: String) -> some View { Text(s).font(.headline).foregroundStyle(Theme.cream) }

    private var intro: some View {
        Group {
            HeroStage(pose: "lateral", progress: 0.35).containerRelativeFrame(.vertical) { h, _ in min(340, h * 0.5) }
            title("Build the V.\nKeep the jokes.", "Home cardio first, then dumbbells, then the real thing. Everything runs on this phone, with no account and no internet.")
            TextField("What should we call you?", text: $p.name).textContentType(.givenName).padding(16).background(Theme.card, in: .rect(cornerRadius: 16))
        }
    }
    private var about: some View {
        Group {
            title("The stats screen", "Used only to estimate food targets. It never leaves your phone.")
            Picker("Sex", selection: $p.sex) { ForEach(Sex.allCases, id: \.self) { Text($0.title) } }.pickerStyle(.segmented)
            VStack(spacing: 14) {
                Stepper("Age: \(p.age)", value: $p.age, in: 13...90)
                Stepper("Height: \(Int(p.heightCm)) cm", value: $p.heightCm, in: 130...220)
                Stepper("Weight: \(p.weightKg, specifier: "%.1f") kg", value: $p.weightKg, in: 35...220, step: 0.5)
            }.panel()
            label("Goal")
            Picker("Goal", selection: $p.goal) { ForEach(Goal.allCases, id: \.self) { Text($0.title) } }.pickerStyle(.segmented)
            Toggle("Hide calorie and protein numbers", isOn: $p.hideNumbers).panel()
        }
    }
    private var training: some View {
        Group {
            title("Pick your difficulty", "It adjusts after every workout, based on how it felt.")
            label("Workouts per week")
            Picker("Workouts per week", selection: $p.daysPerWeek) { ForEach(2...5, id: \.self) { Text("\($0)") } }.pickerStyle(.segmented)
            VStack(spacing: 14) {
                Toggle("Low impact: quiet, knee-friendly, no jumping", isOn: $p.lowImpact)
            }.panel()
            VStack(alignment: .leading, spacing: 10) {
                Toggle("I have a heart condition, chest pain, dizziness, a recent injury, or I'm pregnant", isOn: $health)
                if health { Text("Please get a doctor's okay before you start. We've turned on low impact for you.").font(.subheadline).foregroundStyle(Theme.mango) }
            }.panel().onChange(of: health) { _, on in if on { p.lowImpact = true } }
            label("What do you own?")
            GearPicker(gear: $p.gear)
            label("Food")
            FoodPicker(foods: $p.foods)
            label("How should we talk to you?")
            TonePicker(tones: $p.tones)
        }
    }
    private var schedule: some View {
        Group {
            title("Set the alarms", "Real alarms that ring through Silent and Focus. A different line every day.")
            VStack(spacing: 14) {
                Toggle("Use alarms", isOn: $wantsAlarms)
                if wantsAlarms {
                    DatePicker("Wake up", selection: $wake, displayedComponents: .hourAndMinute)
                    DatePicker("Workout", selection: $train, displayedComponents: .hourAndMinute)
                }
            }.panel()
            Text("You'll also get short reminders through the day: water, lunch, posture, workout, check-in and bedtime. iPhone will ask for permission next. You can change every time later.").foregroundStyle(Theme.muted)
        }
    }
    private func finish() {
        busy = true
        let cal = Calendar.current
        var s = store.state
        s.profile = p; s.onboarded = true
        s.measures = [Measure(date: .now, weight: p.weightKg)]
        let t = cal.dateComponents([.hour, .minute], from: train), w = cal.dateComponents([.hour, .minute], from: wake)
        if wantsAlarms {
            let days: [Int: Set<Int>] = [2: [2, 5], 3: [2, 4, 6], 4: [2, 3, 5, 7], 5: [2, 3, 4, 5, 6]]
            s.alarms = [AlarmSetting(label: "Wake up", kind: "wake", hour: w.hour!, minute: w.minute!, weekdays: Set(1...7)),
                        AlarmSetting(label: "Workout", kind: "workout", hour: t.hour!, minute: t.minute!, weekdays: days[p.daysPerWeek]!, sound: "dhol")]
        }
        func shift(_ c: DateComponents, _ by: Int) -> SlotSetting { let m = (c.hour! * 60 + c.minute! + by + 1440) % 1440; return .init(hour: m / 60, minute: m % 60) }
        s.slots["wake"] = shift(w, 30); s.slots["workout"] = shift(t, -15)
        Task {
            _ = await Reminders.ask()
            if wantsAlarms { _ = await Alarms.shared.ask() }
            store.state = s
            store.refreshReminders(); Alarms.shared.reschedule(s, store.content)
        }
    }
}

struct FoodPicker: View {
    @Binding var foods: Set<String>
    var body: some View {
        HStack { ForEach([("veg", "Vegetarian"), ("egg", "Eggs"), ("chicken", "Chicken")], id: \.0) { k, t in
            Button { if foods.contains(k) { if foods.count > 1 { foods.remove(k) } } else { foods.insert(k) } } label: { Chip(text: t, on: foods.contains(k)) }
                .accessibilityAddTraits(foods.contains(k) ? .isSelected : [])
        } }.buttonStyle(.plain)
    }
}
struct GearPicker: View {
    @Binding var gear: Set<String>
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), alignment: .leading)], alignment: .leading) { ForEach([("dumbbells", "Dumbbells"), ("barbell", "Barbell"), ("pullup", "Pull-up bar")], id: \.0) { k, t in
            Button { if gear.remove(k) == nil { gear.insert(k) } } label: { Chip(text: t, on: gear.contains(k), color: Theme.mint) }.accessibilityAddTraits(gear.contains(k) ? .isSelected : [])
        } }.buttonStyle(.plain)
    }
}
struct TonePicker: View {
    @Binding var tones: Set<Tone>
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)], alignment: .leading) { ForEach(Tone.allCases, id: \.self) { t in
            Button { if tones.contains(t) { if tones.count > 1 { tones.remove(t) } } else { tones.insert(t) } } label: { Chip(text: t.title, on: tones.contains(t), color: Theme.coral) }
                .accessibilityAddTraits(tones.contains(t) ? .isSelected : [])
        } }.buttonStyle(.plain)
    }
}
