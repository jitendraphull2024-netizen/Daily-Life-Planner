import SwiftUI
import WidgetKit

struct GlowEntry: TimelineEntry { let date: Date; let snap: Snapshot? }

/// Everything is worked out in advance: one entry for each change of sky, then one wake-up after midnight.
struct GlowProvider: TimelineProvider {
    func placeholder(in: Context) -> GlowEntry { .init(date: .now, snap: .sample) }
    func getSnapshot(in c: Context, completion: @escaping (GlowEntry) -> Void) { completion(.init(date: .now, snap: Snapshot.load() ?? (c.isPreview ? .sample : nil))) }
    func getTimeline(in: Context, completion: @escaping (Timeline<GlowEntry>) -> Void) {
        let s = Snapshot.load(), cal = Calendar.current, now = Date.now
        let midnight = cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86400))
        let turns = [5, 9, 16, 19].compactMap { cal.date(bySettingHour: $0, minute: 0, second: 0, of: now) }.filter { $0 > now }
        completion(Timeline(entries: ([now] + turns + [midnight]).map { GlowEntry(date: $0, snap: s) }, policy: .after(midnight.addingTimeInterval(60))))
    }
}
struct Face: View {
    @Environment(\.widgetFamily) private var family
    let style: WidgetStyle, entry: GlowEntry
    private var size: WidgetSize? {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *), family == .systemExtraLargePortrait { return .extraLarge }
        #endif
        switch family { case .systemSmall: return .small; case .systemMedium: return .medium; case .systemLarge: return .large; default: return nil }
    }
    var body: some View {
        Group {
            if let s = entry.snap { if let size { WidgetFace(style: style, size: size, snap: s, date: entry.date) } else { lock(s) } }
            else { Text("Open GlowUp once to fill this in.").font(.subheadline) }
        }.containerBackground(for: .widget) { WidgetBackground(style: style, snap: entry.snap ?? Snapshot(), date: entry.date) }
    }
    @ViewBuilder private func lock(_ s: Snapshot) -> some View {
        let n = s.waterDay == Snapshot.key(entry.date) ? s.water : 0
        switch family {
        case .accessoryCircular:
            if style == .water { Gauge(value: min(8, Double(n)), in: 0...8) { Image(systemName: "drop.fill") } currentValueLabel: { Text("\(n)") }.gaugeStyle(.accessoryCircular) }
            else { Gauge(value: Double(min(s.week, s.target)), in: 0...Double(max(1, s.target))) { VShape().frame(width: 12, height: 11) } currentValueLabel: { Text("\(s.week)/\(s.target)") }.gaugeStyle(.accessoryCircular) }
        case .accessoryInline: Text("\(s.week)/\(s.target), next: \(s.workout)")
        default: VStack(alignment: .leading) { Text(style == .idea && s.day == Snapshot.key(entry.date) ? s.lesson : s.workout).font(.headline).lineLimit(2); Text("\(s.week) of \(s.target) this week").font(.caption) }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
private func families(_ style: WidgetStyle) -> [WidgetFamily] {
    var f: [WidgetFamily] = [.systemSmall, .systemMedium]
    if style == .dashboard || style == .idea { f.append(.systemLarge) }
    #if compiler(>=6.4)
    if style == .dashboard, #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
    #endif
    switch style { case .dashboard: f += [.accessoryRectangular, .accessoryInline]; case .idea: f.append(.accessoryRectangular); default: f.append(.accessoryCircular) }
    return f
}
// The first kind keeps its old name, so a widget that is already on the Home Screen keeps working.
struct DashboardWidget: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "glowup", provider: GlowProvider()) { Face(style: .dashboard, entry: $0) }.configurationDisplayName("Dashboard").description("Your V, next workout and the day at a glance.").supportedFamilies(families(.dashboard)) } }
struct IdeaWidget: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "idea", provider: GlowProvider()) { Face(style: .idea, entry: $0) }.configurationDisplayName("Today's idea").description("One lesson and one thing to do.").supportedFamilies(families(.idea)) } }
struct WeekWidget: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "week", provider: GlowProvider()) { Face(style: .week, entry: $0) }.configurationDisplayName("Your week").description("A V for every workout you planned.").supportedFamilies(families(.week)) } }
struct WaterWidget: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "water", provider: GlowProvider()) { Face(style: .water, entry: $0) }.configurationDisplayName("Water").description("Tap to add a glass.").supportedFamilies(families(.water)) } }
@main struct GlowWidgets: WidgetBundle { var body: some Widget { DashboardWidget(); IdeaWidget(); WeekWidget(); WaterWidget() } }
