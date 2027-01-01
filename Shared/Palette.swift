import SwiftUI
import Observation

struct Sky: Equatable { let top, mid, low: Color }
enum Scenery { case stars, rain, peaks, powder, grid, track }

/// One theme. Themes are colours and a few drawn lines, so six of them cost no storage.
struct Palette: Identifiable {
    let id, name, note: String
    var light = false
    let scenery: Scenery
    /// primary, secondary, text and paper, quiet text, success, background, card, hairline
    let mango, coral, cream, muted, mint, plum, card, line: Color
    let onSky, night: Color
    let skies: [Sky]        // dawn, day, evening, night

    func sky(hour: Int) -> Sky { skies[hour < 5 || hour >= 19 ? 3 : hour < 9 ? 0 : hour < 16 ? 1 : 2] }
    static func named(_ id: String) -> Palette { all.first { $0.id == id } ?? all[0] }

    private static func h(_ x: UInt32) -> Color { Color(red: Double(x >> 16 & 255) / 255, green: Double(x >> 8 & 255) / 255, blue: Double(x & 255) / 255) }
    private static func s(_ a: UInt32, _ b: UInt32, _ c: UInt32) -> Sky { Sky(top: h(a), mid: h(b), low: h(c)) }

    private static let sunsetSkies: [Sky] = [s(0x37204F, 0xB8456B, 0xFFB46B), s(0x173463, 0x2F6E9E, 0xF2C36B), s(0x43173F, 0xD14B3C, 0xFFA31A), s(0x110D2C, 0x35205F, 0x8A4480)]
    static let sunset: Palette = Palette(id: "sunset", name: "Sunset", note: "Mango, coral and plum", scenery: .stars,
                mango: h(0xFFB000), coral: h(0xFF6B4D), cream: h(0xFFF2DB), muted: h(0xC9B3CC), mint: h(0x73E0B3), plum: h(0x211226), card: h(0x382140), line: h(0x5C3D66), onSky: h(0xFFFFFF), night: h(0x211226),
                skies: sunsetSkies)
    private static let stealthSkies: [Sky] = [s(0x000000, 0x1A1C20, 0x4A4E55), s(0x000000, 0x22252A, 0x62676F), s(0x000000, 0x1A1C20, 0x4A4E55), s(0x000000, 0x0D0E10, 0x2C2F34)]
    static let stealth: Palette = Palette(id: "stealth", name: "Stealth", note: "True black. Lightest on battery", scenery: .grid,
                mango: h(0xF5F5F5), coral: h(0x9EA3AB), cream: h(0xFFFFFF), muted: h(0xA2A6AD), mint: h(0xD6FF5C), plum: h(0x000000), card: h(0x141517), line: h(0x33363B), onSky: h(0xFFFFFF), night: h(0x000000),
                skies: stealthSkies)
    private static let monsoonSkies: [Sky] = [s(0x0E3A42, 0x3B7A78, 0xC9D8A0), s(0x17474F, 0x4C8D8C, 0xA9CDBE), s(0x0C2F38, 0x2E6F64, 0xE0B94A), s(0x04151A, 0x0F3D42, 0x2C6E66)]
    static let monsoon: Palette = Palette(id: "monsoon", name: "Monsoon", note: "Rain, wet leaves and turmeric", scenery: .rain,
                mango: h(0xFFD23F), coral: h(0x35C9B0), cream: h(0xEAF7F2), muted: h(0xA5C4BF), mint: h(0x8BEA9C), plum: h(0x07201F), card: h(0x123534), line: h(0x2C5856), onSky: h(0xFFFFFF), night: h(0x07201F),
                skies: monsoonSkies)
    private static let holiSkies: [Sky] = [s(0x3A1466, 0xC23A8E, 0xFFB03A), s(0x2A1B7A, 0x7D46D6, 0xFF7AB8), s(0x3A0F5C, 0xD22F7C, 0xFF8A3A), s(0x100828, 0x45207E, 0xB23A96)]
    static let holi: Palette = Palette(id: "holi", name: "Holi", note: "Pink powder, blue hour", scenery: .powder,
                mango: h(0xFF5CAB), coral: h(0x8B6BFF), cream: h(0xFFF0FA), muted: h(0xC3B4E0), mint: h(0x35E6CC), plum: h(0x160B2B), card: h(0x281848), line: h(0x4A3478), onSky: h(0xFFFFFF), night: h(0x160B2B),
                skies: holiSkies)
    private static let ladakhSkies: [Sky] = [s(0x1B2A5C, 0x6C6BB0, 0xFFC2A1), s(0x0D3A75, 0x3B86C8, 0xBFE6F7), s(0x1A1F55, 0x7A5AA8, 0xFF9E7A), s(0x050B1F, 0x12305C, 0x2F6C93)]
    static let ladakh: Palette = Palette(id: "ladakh", name: "Ladakh", note: "Thin air, cold lake, first light", scenery: .peaks,
                mango: h(0x7FDBFF), coral: h(0x5B8CFF), cream: h(0xEFF8FF), muted: h(0xA6BCD6), mint: h(0x8CF0C8), plum: h(0x081426), card: h(0x13263F), line: h(0x2E4767), onSky: h(0xFFFFFF), night: h(0x081426),
                skies: ladakhSkies)
    private static let chalkSkies: [Sky] = [s(0xF6D9CC, 0xF9C0A4, 0xFFE3A8), s(0xBFE0F5, 0xD6ECF8, 0xFFF3D1), s(0xF7C7A3, 0xF59E78, 0xFFD58A), s(0xC3CDEB, 0xD5D3EE, 0xF3D9E4)]
    static let chalk: Palette = Palette(id: "chalk", name: "Track day", note: "Bright and clean, for daylight", light: true, scenery: .track,
                mango: h(0xC93A16), coral: h(0xE0691F), cream: h(0x14213D), muted: h(0x4E5D75), mint: h(0x0C7A58), plum: h(0xF1F5F9), card: h(0xFFFFFF), line: h(0xC7D2DF), onSky: h(0x14213D), night: h(0x14213D),
                skies: chalkSkies)
    static let all: [Palette] = [sunset, stealth, monsoon, holi, ladakh, chalk]
}

@Observable final class ThemeBox {
    static let shared = ThemeBox()
    var palette = Palette.all[0]
}

/// The app's signature: a V that fills from the point up as the phase progresses.
struct VShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let w = r.width, h = r.height
            p.move(to: .init(x: r.minX, y: r.minY)); p.addLine(to: .init(x: r.minX + w * 0.28, y: r.minY))
            p.addLine(to: .init(x: r.midX, y: r.minY + h * 0.52)); p.addLine(to: .init(x: r.maxX - w * 0.28, y: r.minY))
            p.addLine(to: .init(x: r.maxX, y: r.minY)); p.addLine(to: .init(x: r.midX, y: r.maxY)); p.closeSubpath()
        }
    }
}
struct FilledV: View {
    let palette: Palette, progress: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottom) {
                // A darker copy behind gives the V an edge, like a cut-out letter.
                VShape().fill(palette.night.opacity(palette.light ? 0.16 : 0.5)).offset(x: g.size.width * 0.03, y: g.size.height * 0.03)
                VShape().fill(palette.onSky.opacity(0.2))
                LinearGradient(colors: [palette.mango.mix(with: palette.light ? palette.coral : .white, by: 0.55), palette.mango, palette.coral], startPoint: .top, endPoint: .bottom)
                    .mask(alignment: .bottom) { Rectangle().frame(height: g.size.height * max(0.05, min(1, progress))) }.mask(VShape())
                VShape().stroke(palette.onSky.opacity(0.35), lineWidth: 1)
            }
        }
    }
}
