import SwiftUI

/// Drawn once per size, never animated: weather for each theme that costs no battery.
struct SceneryView: View {
    let palette: Palette; var hour = Sky.hour
    var body: some View {
        Canvas { ctx, size in
            let W = Double(size.width), H = Double(size.height); var r = SeededRandom(77)
            func rnd(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &r) }
            func line(_ x: Double, _ y: Double, _ x2: Double, _ y2: Double, _ o: Double, _ w: Double = 1) { ctx.stroke(Path { $0.move(to: .init(x: x, y: y)); $0.addLine(to: .init(x: x2, y: y2)) }, with: .color(palette.onSky.opacity(o)), lineWidth: w) }
            func dot(_ x: Double, _ y: Double, _ d: Double, _ c: Color) { ctx.fill(Path(ellipseIn: .init(x: x, y: y, width: d, height: d)), with: .color(c)) }
            switch palette.scenery {
            case .stars: stars(ctx, W, H, rnd, dot)
            case .rain:
                for _ in 0..<120 {
                    let x = rnd(0, W * 1.1), y = rnd(0, H * 0.62), l = rnd(12, 34)
                    line(x, y, x - l * 0.22, y + l, rnd(0.08, 0.34), rnd(0.7, 1.5))
                }
            case .powder:
                let inks: [Color] = [palette.mango, palette.coral, palette.mint, .yellow]
                for i in 0..<46 {
                    let d = rnd(4, 70), x = rnd(-20, W), y = rnd(0, H * 0.58)
                    let o: Double = d > 30 ? 0.10 : rnd(0.25, 0.7)
                    dot(x, y, d, inks[i % 4].opacity(o))
                }
            case .peaks:
                ridge(ctx, W, H, base: 0.50, rise: 0.22, opacity: 0.30, rnd)
                ridge(ctx, W, H, base: 0.58, rise: 0.16, opacity: 0.55, rnd)
            case .grid:
                let y0 = H * 0.36
                for i in -9...9 { let k = Double(i); line(W / 2 + k * W * 0.045, y0, W / 2 + k * W * 0.34, H * 0.72, 0.16) }
                for i in 0..<9 { let k = Double(i), y = y0 + H * 0.36 * pow(k / 8, 1.8); line(0, y, W, y, 0.05 + 0.02 * k) }
            case .track:
                for i in 0..<7 {
                    let g = Double(i) * 24, lane = CGRect(x: -W * 0.25 + g, y: H * 0.10 + g, width: W * 1.5 - 2 * g, height: H * 0.62 - 2 * g)
                    ctx.stroke(Path(ellipseIn: lane), with: .color(.white.opacity(0.65)), lineWidth: 2.5)
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }

    private func stars(_ ctx: GraphicsContext, _ W: Double, _ H: Double, _ rnd: (Double, Double) -> Double, _ dot: (Double, Double, Double, Color) -> Void) {
        if hour < 6 || hour >= 19 {
            for _ in 0..<70 { let x = rnd(0, W), y = rnd(0, H * 0.5), d = rnd(1, 2.6), o = rnd(0.25, 0.9); dot(x, y, d, palette.onSky.opacity(o)) }
        } else {
            let d = W * 0.9, sun = CGRect(x: (W - d) / 2, y: H * 0.16, width: d, height: d)
            let glow = Gradient(colors: [palette.onSky.opacity(0.22), palette.onSky.opacity(0)])
            ctx.fill(Path(ellipseIn: sun), with: .radialGradient(glow, center: CGPoint(x: sun.midX, y: sun.midY), startRadius: 0, endRadius: d / 2))
        }
    }
    private func ridge(_ ctx: GraphicsContext, _ W: Double, _ H: Double, base: Double, rise: Double, opacity: Double, _ rnd: (Double, Double) -> Double) {
        var pts: [CGPoint] = []
        for i in 0...7 {
            let up: Double = i % 2 == 0 ? rnd(0, rise * 0.35) : rnd(rise * 0.55, rise)
            pts.append(CGPoint(x: W * Double(i) / 7, y: H * (base - up)))
        }
        pts.append(CGPoint(x: W, y: H)); pts.append(CGPoint(x: 0, y: H))
        let fade = Gradient(colors: [palette.night.opacity(opacity), palette.night.opacity(0)])
        ctx.fill(Path { $0.addLines(pts); $0.closeSubpath() }, with: .linearGradient(fade, startPoint: CGPoint(x: 0, y: H * (base - rise)), endPoint: CGPoint(x: 0, y: H * 0.72)))
    }
}

struct ThemeGallery: View {
    @Environment(Store.self) private var store
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                ForEach(Palette.all) { p in
                    let on = store.state.theme == p.id
                    Button { withAnimation(.smooth(duration: 0.35)) { store.setTheme(p.id) } } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            ZStack { SkyView(sky: p.sky(hour: Sky.hour)); SceneryView(palette: p); FilledV(palette: p, progress: 0.6).frame(width: 84, height: 78) }
                                .frame(height: 190).clipShape(.rect(cornerRadius: 22))
                                .overlay(alignment: .topTrailing) { if on { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(p.onSky).padding(10) } }
                                .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(on ? Theme.cream : .clear, lineWidth: 3) }
                            Text(p.name).font(.headline).foregroundStyle(Theme.cream)
                            Text(p.note).font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        }
                    }.buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
                }
            }.padding(18)
            Text("Widgets follow your theme. The sky changes through the day in every one.").font(.footnote).foregroundStyle(Theme.muted).padding(.horizontal, 18).padding(.bottom, 24)
        }.background(Theme.plum).navigationTitle("Themes").toolbarTitleDisplayMode(.inline).sensoryFeedback(.selection, trigger: store.state.theme)
    }
}
struct WidgetGallery: View {
    @Environment(Store.self) private var store
    @State private var style = WidgetStyle.dashboard
    @State private var size = CommandLine.arguments.contains("-xl") ? WidgetSize.extraLarge : .large
    var body: some View {
        let s = store.snapshot, shown = style.sizes.contains(size) ? size : style.sizes.last!
        ScrollView {
            VStack(spacing: 18) {
                Picker("Widget", selection: $style) { ForEach(WidgetStyle.allCases) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                WidgetFace(style: style, size: shown, snap: s, date: .now, live: false).padding(16).frame(width: shown.size.width, height: shown.size.height)
                    .background { WidgetBackground(style: style, snap: s, date: .now) }.clipShape(.rect(cornerRadius: 24)).shadow(color: .black.opacity(0.35), radius: 18, y: 8)
                ScrollView(.horizontal) { HStack { ForEach(style.sizes) { z in Button { withAnimation(.smooth) { size = z } } label: { Chip(text: z.name, on: z == shown) }.buttonStyle(.plain) } } }.scrollIndicators(.hidden)
                VStack(alignment: .leading, spacing: 8) {
                    Text(style.note).font(.headline).foregroundStyle(Theme.cream)
                    Text("To add it: hold an empty spot on your Home Screen, tap Edit, Add Widget, then GlowUp. Lock Screen versions are under Customize.").foregroundStyle(Theme.muted)
                }.panel()
            }.padding(18)
        }.background(Theme.plum).navigationTitle("Widgets").toolbarTitleDisplayMode(.inline)
    }
}
