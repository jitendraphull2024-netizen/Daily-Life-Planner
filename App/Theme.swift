import SwiftUI

/// Colours come from the chosen palette. Any view that reads one redraws when the theme changes.
enum Theme {
    static var p: Palette { ThemeBox.shared.palette }
    static var mango: Color { p.mango }
    static var coral: Color { p.coral }
    static var cream: Color { p.cream }
    static var muted: Color { p.muted }
    static var mint: Color { p.mint }
    static var plum: Color { p.plum }
    static var card: Color { p.card }
    static var line: Color { p.line }
    static var onSky: Color { p.onSky }
    static var night: Color { p.night }
    static let stageText = Color(red: 1, green: 0.96, blue: 0.90)
    static let sea = Color(red: 0.05, green: 0.20, blue: 0.29)
    static var backdrop: some View { Backdrop() }
    /// Full speed is 30 frames a second, half that in Low Power Mode.
    static var frame: Double { ProcessInfo.processInfo.isLowPowerModeEnabled ? 1 / 15 : 1 / 30 }
}
extension Font {
    static func loud(_ s: Font.TextStyle) -> Font { .system(s, weight: .black).width(.expanded) }
}
extension View {
    func panel(_ fill: Color = Theme.card) -> some View { padding(18).frame(maxWidth: .infinity, alignment: .leading).background(fill, in: .rect(cornerRadius: 28)) }
    func screen(_ title: String) -> some View {
        scrollContentBackground(.hidden).background(Theme.backdrop).navigationTitle(title).toolbarTitleDisplayMode(.inlineLarge)
    }
}
struct BigButton: ButtonStyle {
    var fill = Theme.mango
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.headline.weight(.heavy)).foregroundStyle(Theme.plum).frame(maxWidth: .infinity, minHeight: 58)
            .background(LinearGradient(colors: [fill, fill.mix(with: Theme.coral, by: 0.22)], startPoint: .topLeading, endPoint: .bottomTrailing), in: .capsule).scaleEffect(c.isPressed ? 0.97 : 1).animation(.spring(duration: 0.25, bounce: 0.4), value: c.isPressed)
    }
}
struct Chip: View {
    let text: String; var on = true; var color = Theme.mango
    var body: some View {
        Text(text).font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 10)
            .foregroundStyle(on ? Theme.plum : Theme.cream).background(on ? color : Theme.line.opacity(0.6), in: .capsule)
    }
}

struct VMeter: View {
    let progress: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottom) {
                VShape().fill(Theme.line)
                Rectangle().fill(LinearGradient(colors: [Theme.mango, Theme.coral], startPoint: .top, endPoint: .bottom))
                    .frame(height: g.size.height * max(0.04, progress))
                    .frame(maxHeight: .infinity, alignment: .bottom).mask(VShape())
            }
        }
        .accessibilityLabel("Phase progress").accessibilityValue("\(Int(progress * 100)) percent")
    }
}

// MARK: Animated exercise figure

struct Pose: Decodable { let view: String; let frames: [[Double]]; let arm, leg, dur: Double; let db: Int; let prop: String }

private struct P2 { var x, y: Double }

struct FigureView: View {
    static let poses: [String: Pose] = Store.bundled("poses", [String: Pose].self)
    let pose: String
    var paused = false
    var outlined = false       // sticker outline, for bright backgrounds
    var onStage = false        // the workout screen is dark in every theme
    var restsAfter: Double? = nil   // stop moving after this many seconds; a tap plays it again
    @State private var resting = false
    @State private var plays = 0
    var still = false          // list thumbnails: draw once instead of animating dozens of rows
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(pose: String, paused: Bool = false, outlined: Bool = false, onStage: Bool = false, restsAfter: Double? = nil, still: Bool = false) {
        self.pose = pose; self.paused = paused; self.outlined = outlined; self.onStage = onStage; self.restsAfter = restsAfter; self.still = still
    }
    var body: some View {
        let _ = Theme.p.id     // redraw on a theme change, even when nothing moves
        Group {
            if still { canvas(at: nil) } else { TimelineView(.animation(minimumInterval: Theme.frame, paused: paused || resting)) { t in canvas(at: t.date.timeIntervalSinceReferenceDate) } }
        }
        .contentShape(.rect)
        .onTapGesture { if resting { resting = false; plays += 1 } }.allowsHitTesting(restsAfter != nil)
        .task(id: plays) { if let restsAfter { try? await Task.sleep(for: .seconds(restsAfter)); if !Task.isCancelled { resting = true } } }
        .accessibilityHidden(true)
    }
    private func canvas(at time: Double?) -> some View {
        Canvas { ctx, size in
            guard let p = Self.poses[pose] else { return }
            if outlined { draw(p, &ctx, size, time ?? 0, outline: true) }
            draw(p, &ctx, size, time ?? p.dur * (reduceMotion ? 2.5 : 1))
        }
    }

    private func keyframe(_ p: Pose, _ time: Double) -> [Double] {
        // Ping-pong through the frames; multi-frame moves loop back through the same path.
        let n = p.frames.count, dur = p.dur * (reduceMotion ? 2.5 : 1)
        let span = Double(max(1, (n - 1) * 2)), x = (time / dur).truncatingRemainder(dividingBy: span)
        let i = Int(x), f = x - Double(i), e = f * f * (3 - 2 * f)
        func at(_ k: Int) -> [Double] { let k = k % Int(span); return p.frames[k < n ? k : 2 * (n - 1) - k] }
        return zip(at(i), at(i + 1)).map { $0 + ($1 - $0) * e }
    }

    private func draw(_ p: Pose, _ ctx: inout GraphicsContext, _ size: CGSize, _ time: Double, outline: Bool = false) {
        let extra = outline ? 3.4 : 0.0
        func ink(_ c: Color) -> Color { outline ? (onStage ? Theme.night : Theme.plum) : c }
        let skin = onStage ? Theme.stageText : Theme.cream
        let f = keyframe(p, time), W = Double(size.width), H = Double(size.height), s = min(W / 100, H / 96)
        let ox = (W - 100 * s) / 2, oy = (H - 96 * s) / 2 + 4 * s
        func pt(_ x: Double, _ y: Double) -> CGPoint { .init(x: ox + x * s, y: oy + y * s) }
        func limb(_ a: P2, _ b: P2, _ c: P2, _ col: Color, _ w: Double) {
            ctx.stroke(Path { $0.move(to: pt(a.x, a.y)); $0.addLine(to: pt(b.x, b.y)); $0.addLine(to: pt(c.x, c.y)) }, with: .color(ink(col)), style: .init(lineWidth: (w + extra) * s, lineCap: .round, lineJoin: .round))
        }
        func ik(_ a: P2, _ t: P2, _ l1: Double, _ l2: Double, _ bend: Double) -> (P2, P2) {
            let dx: Double = t.x - a.x, dy: Double = t.y - a.y, base: Double = atan2(dy, dx)
            let d: Double = min(max(hypot(dx, dy), abs(l1 - l2) + 0.01), l1 + l2 - 0.01)
            let cosine: Double = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
            let ang: Double = base - bend * acos(min(1, max(-1, cosine)))
            return (.init(x: a.x + l1 * cos(ang), y: a.y + l1 * sin(ang)), .init(x: a.x + d * cos(base), y: a.y + d * sin(base)))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: ox + 8 * s, y: oy + 88.5 * s, width: 84 * s, height: 5 * s)), with: .color(.black.opacity(0.28)))
        if p.prop == "bar" { ctx.stroke(Path { $0.move(to: pt(20, 8)); $0.addLine(to: pt(80, 8)) }, with: .color(Theme.muted), style: .init(lineWidth: 2.6 * s, lineCap: .round)) }
        if p.prop == "bench" { ctx.fill(Path(roundedRect: CGRect(x: ox + 4 * s, y: oy + 79 * s, width: 24 * s, height: 11 * s), cornerRadius: 2 * s), with: .color(Theme.line)) }
        if p.prop == "benchR" { ctx.fill(Path(roundedRect: CGRect(x: ox + 60 * s, y: oy + 73 * s, width: 30 * s, height: 17 * s), cornerRadius: 2 * s), with: .color(Theme.line)) }

        let r = f[2] * .pi / 180, hip = P2(x: f[0], y: f[1]), sh = P2(x: f[0] + 25 * sin(r), y: f[1] + 25 * cos(r))
        let front = p.view == "front", sw = front ? 8.0 : 0, hw = front ? 4.0 : 0
        let far = front ? Theme.mango : Theme.coral.mix(with: Theme.night, by: 0.45)
        var hands: [P2] = []
        func side(_ i: Int) {
            let sg = i == 0 ? -1.0 : 1.0, col = i == 0 ? far : Theme.mango, o = i * 2
            let (k, foot) = ik(.init(x: hip.x + sg * hw, y: hip.y), .init(x: f[7 + o], y: f[8 + o]), 19, 18, front ? sg : p.leg)
            limb(.init(x: hip.x + sg * hw, y: hip.y), k, foot, col, 5.4)
            let (e, hand) = ik(.init(x: sh.x + sg * sw, y: sh.y), .init(x: f[3 + o], y: f[4 + o]), 13, 12, front ? sg : p.arm)
            limb(.init(x: sh.x + sg * sw, y: sh.y), e, hand, i == 0 ? far : Theme.coral, 4.4)
            hands.append(hand)
        }
        side(0)
        let neck = P2(x: (hip.x + sh.x) / 2, y: (hip.y + sh.y) / 2)
        if front {
            let shape = Path { q in
                q.move(to: pt(sh.x - 9, sh.y - 1)); q.addLine(to: pt(sh.x + 9, sh.y - 1)); q.addLine(to: pt(hip.x + 5, hip.y + 1)); q.addLine(to: pt(hip.x - 5, hip.y + 1)); q.closeSubpath()
            }
            ctx.fill(shape, with: .color(ink(skin))); ctx.stroke(shape, with: .color(ink(skin)), style: .init(lineWidth: (3 + extra) * s, lineJoin: .round))
        } else { limb(hip, neck, sh, skin, 8) }
        let c = pt(f[0] + 34.5 * sin(r), f[1] + 34.5 * cos(r)), hr = (5.6 + extra / 2) * s
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - hr, y: c.y - hr, width: hr * 2, height: hr * 2)), with: .color(ink(skin)))
        side(1)
        guard !outline else { return }
        let show = p.db == 0 ? [] : (p.db == 2 ? hands : [hands[1]])
        for h in show {
            let q = pt(h.x, h.y)
            ctx.fill(Path(roundedRect: CGRect(x: q.x - 6 * s, y: q.y - 1.2 * s, width: 12 * s, height: 2.4 * s), cornerRadius: s), with: .color(Theme.muted))
            for d in [-6.0, 3.0] { ctx.fill(Path(roundedRect: CGRect(x: q.x + d * s, y: q.y - 3.6 * s, width: 3 * s, height: 7.2 * s), cornerRadius: s), with: .color(Theme.p.light && !onStage ? Theme.cream : .white)) }
        }
    }
}
