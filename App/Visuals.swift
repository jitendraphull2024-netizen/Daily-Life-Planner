import SwiftUI

// MARK: Sky. The one place the app spends its colour: it follows the real time of day.

struct Sky: Equatable {
    let top, mid, low: Color
    static func at(_ date: Date = .now) -> Sky {
        if let i = CommandLine.arguments.firstIndex(of: "-hour"), CommandLine.arguments.count > i + 1, let h = Int(CommandLine.arguments[i + 1]) { return at(hour: h) }
        return at(hour: Calendar.current.component(.hour, from: date))
    }
    static func at(hour: Int) -> Sky {
        switch hour {
        case 5..<9: Sky(top: c(0x37204F), mid: c(0xB8456B), low: c(0xFFB46B))
        case 9..<16: Sky(top: c(0x173463), mid: c(0x2F6E9E), low: c(0xF2C36B))
        case 16..<19: Sky(top: c(0x43173F), mid: c(0xD14B3C), low: c(0xFFA31A))
        default: Sky(top: c(0x110D2C), mid: c(0x35205F), low: c(0x8A4480))
        }
    }
    private static func c(_ h: UInt32) -> Color { Color(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
}

struct SkyView: View {
    var sky = Sky.at()
    var body: some View {
        MeshGradient(width: 3, height: 3,
                     points: [[0, 0], [0.5, 0], [1, 0], [0, 0.45], [0.62, 0.55], [1, 0.38], [0, 1], [0.5, 1], [1, 1]],
                     colors: [sky.top, sky.top, sky.top, sky.mid, sky.mid, sky.top, sky.low, sky.mid, sky.low])
            .accessibilityHidden(true)
    }
}

/// Behind every tab: a band of sky that melts into plum, so content below stays calm and readable.
struct Backdrop: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.plum
            SkyView().frame(height: 380).mask(LinearGradient(colors: [.black.opacity(0.75), .clear], startPoint: .top, endPoint: .bottom))
        }.ignoresSafeArea()
    }
}

// MARK: Hero: the trainer in front of a monumental V

struct HeroStage: View {
    let pose: String
    let progress: Double
    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width * 0.94, g.size.height * 1.12)
            ZStack(alignment: .bottom) {
                ZStack(alignment: .bottom) {
                    VShape().fill(Theme.plum.opacity(0.42))
                    LinearGradient(colors: [Theme.cream, Theme.mango, Theme.coral], startPoint: .top, endPoint: .bottom)
                        .mask(alignment: .bottom) { Rectangle().frame(height: g.size.height * 0.92 * max(0.05, progress)) }
                        .mask(VShape())
                }.frame(width: w, height: g.size.height * 0.92)
                FigureView(pose: pose, outlined: true).frame(height: g.size.height * 0.8)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Phase progress").accessibilityValue("\(Int(progress * 100)) percent")
    }
}

// MARK: Water you can see

struct Wave: Shape {
    var level: Double, phase: Double
    var animatableData: AnimatablePair<Double, Double> { get { .init(level, phase) } set { level = newValue.first; phase = newValue.second } }
    func path(in r: CGRect) -> Path {
        Path { p in
            let y = r.maxY - r.height * level, a = level <= 0 || level >= 1 ? 0 : 5.0
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            for i in 0...40 { let t = Double(i) / 40; p.addLine(to: CGPoint(x: r.minX + r.width * t, y: y + a * sin(t * 2 * .pi * 1.3 + phase))) }
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.closeSubpath()
        }
    }
}
/// Tap anywhere to drink. The tile fills; no separate chart needed.
struct WaterTile: View {
    @Environment(Store.self) private var store
    @State private var sway = 0.0
    var body: some View {
        let n = store.today.water, level = min(1, Double(n) / 8)
        Button { withAnimation(.spring(duration: 0.7, bounce: 0.35)) { store.drink(); sway += 5 } } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(n)").font(.system(size: 54, weight: .black).width(.expanded)).contentTransition(.numericText(value: Double(n)))
                Text(n >= 8 ? "glasses. Done." : "of 8 glasses").font(.headline)
                Spacer(minLength: 18)
                Label("Tap to drink", systemImage: "drop.fill").font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white).shadow(color: Theme.sea.opacity(0.8), radius: 3)
            .padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background { ZStack { Theme.sea; Wave(level: level, phase: sway).fill(LinearGradient(colors: [Color(red: 0.18, green: 0.62, blue: 0.66), Color(red: 0.08, green: 0.40, blue: 0.52)], startPoint: .top, endPoint: .bottom)) } }
            .clipShape(.rect(cornerRadius: 28))
        }
        .buttonStyle(Press()).sensoryFeedback(.increase, trigger: n)
        .contextMenu { Button("Remove a glass", systemImage: "minus") { withAnimation { store.drink(-1) } } }
        .accessibilityLabel("\(n) of 8 glasses of water").accessibilityHint("Adds a glass").accessibilityAction(named: "Remove a glass") { store.drink(-1) }
    }
}
/// One V per planned workout. They light up as the week gets done.
struct WeekTile: View {
    @Environment(Store.self) private var store
    var body: some View {
        let t = store.state.profile.daysPerWeek, n = Engine.sessionsThisWeek(store.state.sessions, now: .now)
        let s = Engine.streak(store.state.sessions, target: t, now: .now)
        VStack(alignment: .leading, spacing: 12) {
            Text(n >= t ? "Week won" : "\(t - n) to go").font(.loud(.title2)).foregroundStyle(Theme.cream).minimumScaleFactor(0.7).lineLimit(1)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, t)), spacing: 8) {
                ForEach(0..<t, id: \.self) { i in
                    VShape().fill(i < n ? AnyShapeStyle(LinearGradient(colors: [Theme.mango, Theme.coral], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Theme.line)).aspectRatio(1.1, contentMode: .fit)
                }
            }
            Spacer(minLength: 0)
            Label(s > 0 ? "\(s)-week streak" : "Start a streak", systemImage: "flame.fill").font(.subheadline.weight(.semibold)).foregroundStyle(s > 0 ? Theme.mango : Theme.muted)
        }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(Theme.card, in: .rect(cornerRadius: 28))
            .accessibilityElement(children: .ignore).accessibilityLabel("\(n) of \(t) workouts this week. \(s) week streak.")
    }
}
struct Press: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.96 : 1).animation(.spring(duration: 0.25, bounce: 0.4), value: c.isPressed) }
}

// MARK: The plate: one wedge per meal, protein in the middle

struct PlateView: View {
    let eaten: [Bool]
    let protein: Int
    let target: Int?
    private let colors = [Theme.mango, Theme.mint, Theme.coral, Color(red: 0.55, green: 0.62, blue: 0.98)]
    var body: some View {
        ZStack {
            Circle().fill(Theme.cream)
            Circle().stroke(Theme.plum.opacity(0.10), lineWidth: 2).padding(10)
            ForEach(eaten.indices, id: \.self) { i in
                let a = Double(i) / Double(max(1, eaten.count)), b = Double(i + 1) / Double(max(1, eaten.count))
                Circle().inset(by: 34).trim(from: a + 0.012, to: b - 0.012)
                    .stroke(eaten[i] ? colors[i % 4] : Theme.plum.opacity(0.10), style: .init(lineWidth: 30, lineCap: .butt)).rotationEffect(.degrees(-90))
            }
            VStack(spacing: 0) {
                if let target {
                    Text("\(protein)").font(.system(size: 62, weight: .black).width(.expanded)).contentTransition(.numericText(value: Double(protein))).minimumScaleFactor(0.5).lineLimit(1)
                    Text("of \(target) g protein").font(.subheadline.weight(.semibold))
                } else {
                    Text("\(eaten.filter { $0 }.count)").font(.system(size: 62, weight: .black).width(.expanded)); Text("of \(eaten.count) meals").font(.subheadline.weight(.semibold))
                }
            }.foregroundStyle(Theme.plum).padding(64)
        }
        .aspectRatio(1, contentMode: .fit).frame(maxWidth: 300).frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.5, bounce: 0.3), value: eaten)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge).accessibilityElement(children: .combine)
    }
}

// MARK: Your outline, drawn from your own measurements

struct TorsoShape: Shape {
    var shoulders, waist: Double       // cm around
    func path(in r: CGRect) -> Path {
        // Circumference drives width; the difference is exaggerated a little so small changes are visible.
        let base = 130.0, sw = r.width * min(1, pow(shoulders / base, 1.6)), ww = r.width * 0.92 * min(1, pow(waist / base, 1.6)), x = r.midX
        return Path { p in
            p.move(to: .init(x: x - sw / 2, y: r.minY + r.height * 0.14))
            p.addQuadCurve(to: .init(x: x, y: r.minY), control: .init(x: x - sw * 0.28, y: r.minY + r.height * 0.02))
            p.addQuadCurve(to: .init(x: x + sw / 2, y: r.minY + r.height * 0.14), control: .init(x: x + sw * 0.28, y: r.minY + r.height * 0.02))
            p.addQuadCurve(to: .init(x: x + ww / 2, y: r.maxY), control: .init(x: x + sw * 0.46, y: r.minY + r.height * 0.55))
            p.addLine(to: .init(x: x - ww / 2, y: r.maxY))
            p.addQuadCurve(to: .init(x: x - sw / 2, y: r.minY + r.height * 0.14), control: .init(x: x - sw * 0.46, y: r.minY + r.height * 0.55))
        }
    }
}

// MARK: Celebration

struct VBurst: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var start = Date.now
    var body: some View {
        if !still {
            TimelineView(.animation) { t in
                Canvas { ctx, size in
                    let e = t.date.timeIntervalSince(start)
                    guard e < 3.2 else { return }
                    var rng = SeededRandom(42)
                    for i in 0..<70 {
                        let a = Double.random(in: -2.7 ... -0.45, using: &rng), v = Double.random(in: 340...820, using: &rng), s = Double.random(in: 9...22, using: &rng), spin = Double.random(in: -5...5, using: &rng)
                        let x = Double(size.width) / 2 + cos(a) * v * e, y = Double(size.height) * 0.42 + sin(a) * v * e + 520 * e * e
                        var c = ctx; c.opacity = max(0, 1 - e / 3.2); c.translateBy(x: x, y: y); c.rotate(by: .radians(spin * e))
                        c.fill(VShape().path(in: CGRect(x: -s / 2, y: -s / 2, width: s, height: s)), with: .color([Theme.mango, Theme.coral, Theme.cream, Theme.mint][i % 4]))
                    }
                }
            }.allowsHitTesting(false).ignoresSafeArea().accessibilityHidden(true)
        }
    }
}
