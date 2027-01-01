import SwiftUI
import AppIntents

enum WidgetStyle: String, CaseIterable, Identifiable {
    case dashboard, idea, week, water
    var id: String { rawValue }
    var name: String { switch self { case .dashboard: "Dashboard"; case .idea: "Today's idea"; case .week: "Your week"; case .water: "Water" } }
    var note: String { switch self { case .dashboard: "Your V, next workout and the day at a glance."; case .idea: "One lesson and one thing to do."; case .week: "A V for every workout you planned."; case .water: "Tap to add a glass without opening the app." } }
    var sizes: [WidgetSize] { switch self { case .dashboard: [.small, .medium, .large, .extraLarge]; case .idea: [.small, .medium, .large]; case .week, .water: [.small, .medium] } }
}
enum WidgetSize: String, Identifiable {
    case small, medium, large, extraLarge
    var id: String { rawValue }
    var name: String { switch self { case .small: "Small"; case .medium: "Medium"; case .large: "Large"; case .extraLarge: "Extra large (iOS 27)" } }
    var size: CGSize { switch self { case .small: .init(width: 158, height: 158); case .medium: .init(width: 338, height: 158); case .large: .init(width: 338, height: 354); case .extraLarge: .init(width: 338, height: 550) } }
}

/// Drawn by the widgets and by the gallery inside the app, so what you preview is what you get.
struct WidgetFace: View {
    let style: WidgetStyle, size: WidgetSize, snap: Snapshot, date: Date
    var live = true
    private var p: Palette { Palette.named(snap.theme) }
    private var fresh: Bool { snap.day == Snapshot.key(date) }
    private var water: Int { snap.waterDay == Snapshot.key(date) ? snap.water : 0 }
    private var idea: String { fresh && !snap.lesson.isEmpty ? snap.lesson : "Today's idea is waiting" }
    private var action: String { fresh ? snap.action : "Open GlowUp to get it." }
    private func loud(_ n: CGFloat) -> Font { .system(size: n, weight: .black).width(.expanded) }
    private func serif(_ n: CGFloat) -> Font { .system(size: n, weight: .bold, design: .serif) }

    var body: some View {
        Group {
            switch style {
            case .dashboard: dashboard
            case .idea: ideaFace
            case .week: weekFace
            case .water: waterFace
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).foregroundStyle(p.onSky).dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    // MARK: Dashboard
    @ViewBuilder private var dashboard: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) { FilledV(palette: p, progress: snap.progress).frame(width: 62, height: 58); Spacer(); Text("\(snap.week)/\(snap.target)").font(loud(20)) }
                Spacer(minLength: 0)
                Text(fresh && snap.trained ? "Done for today" : snap.workout).font(loud(17)).lineLimit(2).minimumScaleFactor(0.7)
            }
        case .medium:
            HStack(spacing: 16) {
                FilledV(palette: p, progress: snap.progress).frame(width: 104, height: 98)
                VStack(alignment: .leading, spacing: 6) {
                    Text(fresh && snap.trained ? "Done for today" : snap.workout).font(loud(21)).lineLimit(2).minimumScaleFactor(0.65)
                    Spacer(minLength: 0); vees(16)
                    Text(idea).font(serif(14)).lineLimit(1)
                }
            }
        case .large, .extraLarge:
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .bottom, spacing: 16) {
                    FilledV(palette: p, progress: snap.progress).frame(width: 124, height: 116)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(snap.phase).font(.subheadline.weight(.semibold)).opacity(0.85).lineLimit(1)
                        Text(fresh && snap.trained ? "Done for today" : snap.workout).font(loud(24)).lineLimit(3).minimumScaleFactor(0.6)
                    }
                }
                HStack { vees(20); Spacer(); if snap.streak > 0 { Label("\(snap.streak) weeks", systemImage: "flame.fill").font(.subheadline.weight(.bold)) } }
                page(lines: size == .large ? 3 : 4)
                if size == .extraLarge {
                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(snap.meals.prefix(4), id: \.self) { m in Label(m, systemImage: "fork.knife").font(.subheadline.weight(.medium)).lineLimit(1) }
                        if snap.proteinTarget > 0 { ProgressView(value: min(1, Double(fresh ? snap.protein : 0) / Double(snap.proteinTarget))) { Text("\(fresh ? snap.protein : 0) of \(snap.proteinTarget) g protein").font(.subheadline.weight(.bold)) }.tint(p.mango) }
                    }
                }
                drops
            }
        }
    }
    private func vees(_ h: CGFloat) -> some View {
        HStack(spacing: 5) { ForEach(0..<max(1, snap.target), id: \.self) { i in VShape().fill(i < snap.week ? p.mango : p.onSky.opacity(0.25)).frame(width: h * 1.1, height: h) } }.accessibilityLabel("\(snap.week) of \(snap.target) workouts this week")
    }
    private func page(lines: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(idea).font(serif(19)).lineLimit(2).minimumScaleFactor(0.8); Text(action).font(.subheadline).lineLimit(lines).opacity(0.85) }
            .foregroundStyle(p.plum).padding(13).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(p.cream, in: .rect(cornerRadius: 16))
    }
    private var drops: some View {
        tap { HStack(spacing: 5) { ForEach(0..<8, id: \.self) { i in Image(systemName: i < water ? "drop.fill" : "drop").opacity(i < water ? 1 : 0.55) }; Spacer(); Image(systemName: "plus.circle.fill").font(.title3) }.font(.subheadline.weight(.semibold)).foregroundStyle(p.onSky) }
    }
    @ViewBuilder private func tap<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        if live { Button(intent: WidgetDrinkIntent(), label: v).buttonStyle(.plain).accessibilityLabel("Add a glass of water. \(water) of 8 so far.") } else { v() }
    }

    // MARK: Idea
    private var ideaFace: some View {
        VStack(alignment: .leading, spacing: size == .large ? 14 : 6) {
            Text(idea).font(serif(size == .small ? 19 : size == .medium ? 23 : 36)).lineLimit(size == .small ? 5 : 3).minimumScaleFactor(0.65)
            if size != .small { Text(action).font(size == .large ? .title3 : .subheadline).lineLimit(size == .large ? 6 : 3).opacity(0.85) }
            Spacer(minLength: 0)
            if fresh { Text(snap.source).font(.system(size == .large ? .body : .footnote, design: .serif)).italic().lineLimit(1).opacity(0.8) }
        }.foregroundStyle(p.plum)
    }

    // MARK: Week
    private var weekFace: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(snap.week >= snap.target ? "Week won" : "\(snap.target - snap.week) to go").font(loud(size == .small ? 19 : 26)).lineLimit(1).minimumScaleFactor(0.6)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: size == .small ? min(3, max(1, snap.target)) : max(1, snap.target)), spacing: 8) {
                ForEach(0..<max(1, snap.target), id: \.self) { i in FilledV(palette: p, progress: i < snap.week ? 1 : 0.0).opacity(i < snap.week ? 1 : 0.55).aspectRatio(1.1, contentMode: .fit).frame(maxHeight: 56) }
            }
            Spacer(minLength: 0)
            Label(snap.streak > 0 ? "\(snap.streak)-week streak" : "Start a streak", systemImage: "flame.fill").font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    // MARK: Water
    private var waterFace: some View {
        tap {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(water)").font(loud(size == .small ? 52 : 62)); Text(water >= 8 ? "glasses. Done." : "of 8 glasses").font(.headline)
                    Spacer(minLength: 0); Label("Tap to drink", systemImage: "plus.circle.fill").font(.subheadline.weight(.bold))
                }
                if size == .medium { Spacer(); LazyVGrid(columns: Array(repeating: GridItem(.fixed(30)), count: 4), spacing: 14) { ForEach(0..<8, id: \.self) { i in Image(systemName: i < water ? "drop.fill" : "drop").font(.title).opacity(i < water ? 1 : 0.4) } }.frame(width: 150).frame(maxHeight: .infinity) }
            }.foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).contentShape(.rect)
        }
    }
}
struct WidgetBackground: View {
    let style: WidgetStyle, snap: Snapshot, date: Date
    var body: some View {
        let p = Palette.named(snap.theme), sky = p.sky(hour: Calendar.current.component(.hour, from: date))
        switch style {
        case .idea: p.cream
        case .water:
            GeometryReader { g in ZStack(alignment: .bottom) { Color(red: 0.05, green: 0.20, blue: 0.29)
                LinearGradient(colors: [Color(red: 0.14, green: 0.52, blue: 0.58), Color(red: 0.08, green: 0.38, blue: 0.50)], startPoint: .top, endPoint: .bottom).frame(height: g.size.height * min(1, Double(snap.waterDay == Snapshot.key(date) ? snap.water : 0) / 8)) } }
        default: LinearGradient(colors: p.light ? [sky.top, sky.mid, sky.low] : [sky.top, sky.mid.mix(with: sky.top, by: 0.3), sky.mid.mix(with: p.night, by: 0.35)], startPoint: .top, endPoint: .bottom)
        }
    }
}
