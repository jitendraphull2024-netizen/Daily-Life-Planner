import SwiftUI
import Charts
import PhotosUI
import UniformTypeIdentifiers

// MARK: Fuel

struct FuelView: View {
    @Environment(Store.self) private var store
    @State private var open: String?
    var body: some View {
        let t = Engine.targets(store.state.profile)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    PlateView(eaten: store.plate.map { store.today.meals.contains($0.id) }, protein: store.today.protein, target: t?.protein).padding(.vertical, 8)
                    Text(t.map { "Aim for roughly \($0.kcal) kcal a day. It's an estimate, so adjust it if your weight trend says otherwise." } ?? "Half the plate vegetables, a palm or two of protein, a fist of carbs, a thumb of fat. That's the whole system.").font(.subheadline).foregroundStyle(Theme.cream.opacity(0.85))
                    HStack { Text("Today's plate").font(.loud(.title3)).foregroundStyle(Theme.cream); Spacer(); Button("Swap", systemImage: "shuffle") { var d = store.today; d.swaps += 1; withAnimation { store.today = d } }.buttonStyle(.bordered) }
                    ForEach(Array(store.plate.enumerated()), id: \.offset) { _, m in row(m, numbers: t != nil) }
                    Text("Extra protein").font(.headline).foregroundStyle(Theme.cream)
                    HStack { ForEach([5, 10, 25], id: \.self) { g in Button("+\(g) g") { var d = store.today; d.protein += g; store.today = d }.buttonStyle(.bordered) } }
                    Text("Food values are rough home-cooking estimates. If you have kidney disease, diabetes or a history of disordered eating, follow your doctor or dietitian, not an app.").font(.footnote).foregroundStyle(Theme.muted)
                }.padding(18)
            }.screen("Fuel")
        }
    }
    private func row(_ m: Meal, numbers: Bool) -> some View {
        let on = store.today.meals.contains(m.id)
        return HStack(alignment: .top, spacing: 12) {
            Button { store.toggle(m) } label: { Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title).foregroundStyle(on ? Theme.mint : Theme.muted).frame(width: 44, height: 44) }
                .accessibilityLabel(on ? "Unmark \(m.name)" : "Mark \(m.name) as eaten")
            VStack(alignment: .leading, spacing: 4) {
                Text(m.slot.capitalized).font(.subheadline).foregroundStyle(Theme.coral)
                Text(m.name).font(.headline).foregroundStyle(Theme.cream)
                Text(m.how).font(.subheadline).foregroundStyle(Theme.muted)
                if numbers { Text("\(m.protein) g protein, about \(m.kcal) kcal").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.mango) }
            }
        }.panel().sensoryFeedback(.selection, trigger: on)
    }
}

// MARK: Me

struct MeView: View {
    @Environment(Store.self) private var store
    @State private var adding = false
    @State private var pick: PhotosPickerItem?
    var body: some View {
        let l = Engine.level(store.state.xp)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(l.title).font(.loud(.title)).foregroundStyle(Theme.cream)
                        ProgressView(value: l.progress).tint(Theme.mango)
                        Text("Level \(l.n), \(store.state.xp) aura, \(store.state.sessions.count) workouts").foregroundStyle(Theme.muted)
                    }.panel()
                    NavigationLink { ReviewView() } label: { HStack { Label("Weekly review", systemImage: "calendar.badge.checkmark").font(.headline); Spacer(); Image(systemName: "chevron.right") }.foregroundStyle(Theme.cream).panel() }.buttonStyle(.plain)
                    NavigationLink { WidgetGallery() } label: { HStack { Label("Widgets", systemImage: "square.grid.2x2.fill").font(.headline); Spacer(); Image(systemName: "chevron.right") }.foregroundStyle(Theme.cream).panel() }.buttonStyle(.plain)
                    ratio
                    chart("Weight", "kg", Theme.mango) { $0.weight }
                    chart("Waist", "cm", Theme.coral) { $0.waist }
                    Button("Add measurements", systemImage: "ruler") { adding = true }.buttonStyle(BigButton())
                    photos
                    history
                }.padding(18)
            }.defaultScrollAnchor(demoAnchor).screen("Me").sheet(isPresented: $adding) { MeasureSheet() }
                .onChange(of: pick) { _, p in Task { await add(p) } }
        }
    }
    @ViewBuilder private var ratio: some View {
        let pts = store.state.measures.filter { $0.waist != nil && $0.shoulders != nil }
        VStack(alignment: .leading, spacing: 8) {
            Text("V ratio").font(.headline).foregroundStyle(Theme.cream)
            if let a = pts.first, let b = pts.last {
                let r0 = a.shoulders! / a.waist!, r = b.shoulders! / b.waist!
                VStack(spacing: -4) {
                Circle().fill(Theme.cream).frame(width: 46, height: 46)
                ZStack {
                    TorsoShape(shoulders: b.shoulders!, waist: b.waist!).fill(LinearGradient(colors: [Theme.mango, Theme.coral], startPoint: .top, endPoint: .bottom))
                    if pts.count > 1 { TorsoShape(shoulders: a.shoulders!, waist: a.waist!).stroke(Theme.cream, style: .init(lineWidth: 2, dash: [5, 5])) }
                }.frame(width: 220, height: 190)
                }.frame(maxWidth: .infinity).accessibilityHidden(true)
                if pts.count > 1 { Text("Dashed line: where you started.").font(.footnote).foregroundStyle(Theme.muted) }
                HStack(alignment: .firstTextBaseline) { Text("\(r, specifier: "%.2f")").font(.loud(.largeTitle)).foregroundStyle(Theme.mango); if pts.count > 1 { Text("\(r - r0, specifier: "%+.2f") since you started").foregroundStyle(Theme.mint) } }
                Text("Shoulders divided by waist. Going up means the V is showing. Race your own number, not anyone else's.").font(.subheadline).foregroundStyle(Theme.muted)
            } else { Text("Measure around your shoulders and your waist to start tracking the V.").foregroundStyle(Theme.muted) }
        }.panel()
    }
    @ViewBuilder private func chart(_ name: String, _ unit: String, _ color: Color, _ get: @escaping (Measure) -> Double?) -> some View {
        let pts = store.state.measures.compactMap { m in get(m).map { (m.date, $0) } }
        if pts.count > 1 {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Text(name).font(.headline).foregroundStyle(Theme.cream); Spacer(); Text("\(pts.last!.1, specifier: "%.1f") \(unit)").foregroundStyle(color).bold() }
                Chart(pts, id: \.0) { LineMark(x: .value("Date", $0.0), y: .value(name, $0.1)).foregroundStyle(color).lineStyle(.init(lineWidth: 3)); PointMark(x: .value("Date", $0.0), y: .value(name, $0.1)).foregroundStyle(color) }
                    .chartYScale(domain: .automatic(includesZero: false)).frame(height: 140)
            }.panel()
        }
    }
    private var photos: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("Progress photos").font(.headline).foregroundStyle(Theme.cream); Spacer(); PhotosPicker(selection: $pick, matching: .images) { Label("Add", systemImage: "plus") }.buttonStyle(.bordered) }
            if store.state.photos.isEmpty { Text("Same spot, same light, once a month. They stay on this phone.").foregroundStyle(Theme.muted) }
            ScrollView(.horizontal) { HStack { ForEach(store.state.photos) { p in
                    VStack { Thumb(file: p.file).frame(width: 130, height: 180).clipShape(.rect(cornerRadius: 14)); Text(p.date, format: .dateTime.day().month()).font(.footnote).foregroundStyle(Theme.muted) }
                        .contextMenu { Button("Delete photo", systemImage: "trash", role: .destructive) { try? FileManager.default.removeItem(at: Store.folder.appending(path: p.file)); store.state.photos.removeAll { $0.id == p.id } } }
            } } }
        }.panel()
    }
    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent workouts").font(.headline).foregroundStyle(Theme.cream)
            if store.state.sessions.isEmpty { Text("Nothing yet. The Couch is undefeated.").foregroundStyle(Theme.muted) }
            ForEach(store.state.sessions.sorted { $0.date > $1.date }.prefix(8)) { s in
                HStack { Text(s.name).foregroundStyle(Theme.cream); Spacer(); Text("\(s.minutes) min").foregroundStyle(Theme.muted); Text(s.date, format: .dateTime.day().month()).foregroundStyle(Theme.muted) }.font(.subheadline)
            }
        }.panel()
    }
    private func add(_ item: PhotosPickerItem?) async {
        guard let d = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: d) else { return }
        let k = min(1, 1200 / max(img.size.width, img.size.height)), size = CGSize(width: img.size.width * k, height: img.size.height * k)
        let small = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        let file = "photo-\(UUID().uuidString).heic"
        guard let j = small.heicData() ?? small.jpegData(compressionQuality: 0.8), (try? j.write(to: Store.folder.appending(path: file))) != nil else { return }
        store.state.photos.append(Photo(date: .now, file: file)); pick = nil
    }
}
/// Decodes a small preview off the main thread, so long photo rows scroll smoothly.
struct Thumb: View {
    let file: String
    @State private var image: UIImage?
    var body: some View {
        ZStack { Theme.line; if let image { Image(uiImage: image).resizable().scaledToFill() } }
            .task(id: file) { image = await UIImage(contentsOfFile: Store.folder.appending(path: file).path(percentEncoded: false))?.byPreparingThumbnail(ofSize: CGSize(width: 390, height: 540)) }
            .accessibilityLabel("Progress photo")
    }
}
struct MeasureSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var weight: Double?
    @State private var waist: Double?
    @State private var shoulders: Double?
    var body: some View {
        NavigationStack {
            Form {
                Section { field("Weight, kg", $weight); field("Waist at navel, cm", $waist); field("Around shoulders, cm", $shoulders) } footer: { Text("Fill in what you have. Once a week is plenty; weight jumps around daily.") }
            }.navigationTitle("Measurements").toolbarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") {
                    store.state.measures.append(Measure(date: .now, weight: weight, waist: waist, shoulders: shoulders))
                    if let w = weight, (35...300).contains(w) { store.state.profile.weightKg = w }
                    dismiss()
                }.disabled(![weight, waist, shoulders].contains { ($0 ?? 0) > 0 }) }
            }
        }.presentationDetents([.medium, .large])
    }
    private func field(_ t: String, _ v: Binding<Double?>) -> some View { LabeledContent(t) { TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) } }
}

// MARK: Settings

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var alarms = Alarms.shared
    @State private var importing = false
    @State private var restoring = false
    @State private var note = ""
    @State private var backup: URL?

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Look") {
                    NavigationLink { ThemeGallery() } label: { LabeledContent("Theme", value: Theme.p.name) }
                    NavigationLink("Widgets") { WidgetGallery() }
                }
                Section("Alarms") {
                    if let p = alarms.problem { Text(p).foregroundStyle(Theme.coral) }
                    ForEach($store.state.alarms) { $a in NavigationLink { AlarmEditor(alarm: $a) } label: {
                        VStack(alignment: .leading) { Text(time(a.hour, a.minute)).font(.title2.weight(.bold)).foregroundStyle(a.on ? Theme.cream : Theme.muted); Text(a.on ? a.label : "\(a.label), off").foregroundStyle(Theme.muted) } } }
                        .onDelete { store.state.alarms.remove(atOffsets: $0) }
                    Button("Add alarm", systemImage: "plus") { store.state.alarms.append(AlarmSetting(label: "Alarm", kind: "wake", hour: 7, minute: 0, weekdays: [2, 3, 4, 5, 6])); Task { _ = await alarms.ask() } }
                }
                Section { ForEach(Slot.allCases) { slot in SlotRow(slot: slot) } } header: { Text("Daily reminders") } footer: { Text("They repeat every week by themselves, even offline. Lines reshuffle when you open the app.") }
                Section("Humour") { TonePicker(tones: $store.state.profile.tones).listRowBackground(Color.clear) }
                Section("Training") {
                    Stepper("\(store.state.profile.daysPerWeek) workouts a week", value: $store.state.profile.daysPerWeek, in: 2...5)
                    GearPicker(gear: $store.state.profile.gear)
                    Toggle("Low impact", isOn: $store.state.profile.lowImpact)
                    Toggle("Voice coach", isOn: $store.state.voice)
                }
                Section("Food") {
                    Picker("Goal", selection: $store.state.profile.goal) { ForEach(Goal.allCases, id: \.self) { Text($0.title) } }
                    Toggle("Hide calorie and protein numbers", isOn: $store.state.profile.hideNumbers)
                    FoodPicker(foods: $store.state.profile.foods)
                }
                Section {
                    TextField("https:// content address (optional)", text: $store.state.contentURL).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                    Button(store.loadingFeed ? "Getting fresh content" : "Get fresh content") { Task { await store.getFresh() } }.disabled(store.loadingFeed)
                    if !store.feedStatus.isEmpty { Text(store.feedStatus).foregroundStyle(Theme.muted) }
                    Button("Load a content file") { importing = true }
                    if !store.updateStatus.isEmpty { Text(store.updateStatus).foregroundStyle(Theme.muted) }
                } header: { Text("Content") } footer: { Text("Pack \(store.content.version), \(store.content.updated). GlowUp goes online only when you press the button, never by itself.") }
                Section {
                    if let backup { ShareLink("Save a backup", item: backup) }
                    Button("Restore a backup") { restoring = true }
                    if !note.isEmpty { Text(note).foregroundStyle(Theme.muted) }
                } header: { Text("Backup") } footer: { Text("Includes everything except progress photos.") }
            }
            .navigationTitle("Alarms and settings").toolbarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .onAppear { let u = URL.temporaryDirectory.appending(path: "GlowUp-backup.json"); if let d = try? JSONEncoder().encode(store.state), (try? d.write(to: u)) != nil { backup = u } }
            .onChange(of: store.state.alarms) { apply() }
            .onChange(of: store.state.profile.tones) { apply(); store.refreshReminders() }
            .onChange(of: store.state.slots) { store.refreshReminders() }
            .background {
                Color.clear.fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in read(r) { try? store.install($0) } }
                Color.clear.fileImporter(isPresented: $restoring, allowedContentTypes: [.json]) { r in read(r) { note = store.restore($0) ? "Backup restored." : "That isn't a GlowUp backup." ; apply() } }
            }
        }
    }
    private func apply() { alarms.reschedule(store.state, store.content) }
    private func read(_ r: Result<URL, Error>, _ use: (Data) -> Void) {
        guard let u = try? r.get() else { return }
        let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
        if let d = try? Data(contentsOf: u) { use(d) }
    }
}
@MainActor func time(_ h: Int, _ m: Int) -> String { (Calendar.current.date(from: DateComponents(hour: h, minute: m)) ?? .now).formatted(date: .omitted, time: .shortened) }

struct SlotRow: View {
    @Environment(Store.self) private var store
    let slot: Slot
    var body: some View {
        let s = Binding { store.state.slots[slot.rawValue] ?? AppState.defaultSlots[slot.rawValue]! } set: { store.state.slots[slot.rawValue] = $0 }
        HStack {
            Image(systemName: slot.icon).foregroundStyle(Theme.mango).frame(width: 28)
            Text(slot.title); Spacer()
            if s.wrappedValue.on { DatePicker(slot.title, selection: Binding { Calendar.current.date(from: DateComponents(hour: s.wrappedValue.hour, minute: s.wrappedValue.minute))! } set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0); s.wrappedValue.hour = c.hour!; s.wrappedValue.minute = c.minute! }, displayedComponents: .hourAndMinute).labelsHidden() }
            Toggle(slot.title, isOn: s.on).labelsHidden()
        }
    }
}
struct AlarmEditor: View {
    @Binding var alarm: AlarmSetting
    @State private var testing = false
    var body: some View {
        Form {
            Toggle("On", isOn: $alarm.on)
            DatePicker("Time", selection: Binding { Calendar.current.date(from: DateComponents(hour: alarm.hour, minute: alarm.minute))! } set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0); alarm.hour = c.hour!; alarm.minute = c.minute! }, displayedComponents: .hourAndMinute)
            TextField("Name", text: $alarm.label)
            Picker("Type", selection: $alarm.kind) { Text("Wake up").tag("wake"); Text("Workout").tag("workout") }
            Section("Days") { HStack { ForEach(1...7, id: \.self) { d in
                let on = alarm.weekdays.contains(d)
                Button(Calendar.current.veryShortWeekdaySymbols[d - 1]) { if on { alarm.weekdays.remove(d) } else { alarm.weekdays.insert(d) } }
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 40).foregroundStyle(on ? Theme.plum : Theme.cream).background(on ? Theme.mango : Theme.line, in: .circle)
                    .accessibilityLabel(Calendar.current.weekdaySymbols[d - 1]).accessibilityAddTraits(on ? .isSelected : [])
            } }.buttonStyle(.plain) }
            Section { Picker("Sound", selection: $alarm.sound) { ForEach(Alarms.sounds, id: \.0) { Text($0.1).tag($0.0) } }
                Toggle("Backup alarm 10 minutes later", isOn: $alarm.backup)
                Button(testing ? "Ringing in 10 seconds. Lock your phone." : "Test this alarm") { testing = true; Task { await Alarms.shared.test(alarm); try? await Task.sleep(for: .seconds(12)); testing = false } }.disabled(testing)
            } footer: { Text("Test it once before you trust it with a flight.") }
        }.navigationTitle(alarm.label)
    }
}
