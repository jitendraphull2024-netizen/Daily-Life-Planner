import SwiftUI
import WidgetKit

struct GlowEntry: TimelineEntry { let date: Date; let snap: Snapshot? }
struct GlowProvider: TimelineProvider {
    static let sample = Snapshot(day: Snapshot.key(.now), lesson: "Never miss twice", action: "Do a two-minute version now.", workout: "Wingspan", week: 2, target: 3, streak: 4, water: 5)
    func placeholder(in: Context) -> GlowEntry { .init(date: .now, snap: Self.sample) }
    func getSnapshot(in c: Context, completion: @escaping (GlowEntry) -> Void) { completion(.init(date: .now, snap: c.isPreview ? Self.sample : Snapshot.load())) }
    func getTimeline(in: Context, completion: @escaping (Timeline<GlowEntry>) -> Void) {
        let s = Snapshot.load(), cal = Calendar.current
        let midnight = cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: .now) ?? .now.addingTimeInterval(86400))
        completion(Timeline(entries: [.init(date: .now, snap: s), .init(date: midnight, snap: s)], policy: .after(midnight.addingTimeInterval(3600))))
    }
}
struct GlowWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: GlowEntry
    private let mango = Color(red: 1, green: 0.69, blue: 0), cream = Color(red: 1, green: 0.95, blue: 0.86), muted = Color(red: 0.79, green: 0.70, blue: 0.80)
    var body: some View {
        Group {
            if let s = entry.snap {
                let fresh = s.day == Snapshot.key(entry.date)
                switch family {
                case .accessoryRectangular:
                    VStack(alignment: .leading) { Text(fresh ? s.lesson : s.workout).font(.headline).lineLimit(2); Text("\(s.week)/\(s.target) this week").font(.caption) }.frame(maxWidth: .infinity, alignment: .leading)
                case .systemMedium:
                    VStack(alignment: .leading, spacing: 6) {
                        Text(fresh ? s.lesson : "Today's idea is waiting").font(.title3.weight(.black)).foregroundStyle(cream).lineLimit(2)
                        Text(fresh ? s.action : "Open GlowUp to get it.").font(.subheadline).foregroundStyle(muted).lineLimit(3)
                        Spacer(minLength: 0)
                        HStack { Label(s.workout, systemImage: "dumbbell.fill").lineLimit(1); Spacer(); Text("\(s.week)/\(s.target)"); if s.streak > 0 { Label("\(s.streak)", systemImage: "flame.fill") } }.font(.subheadline.weight(.bold)).foregroundStyle(mango)
                    }
                default:
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(s.week)/\(s.target)").font(.system(size: 40, weight: .black).width(.expanded)).foregroundStyle(mango).minimumScaleFactor(0.6)
                        Text("this week").font(.subheadline).foregroundStyle(muted)
                        Spacer(minLength: 0)
                        Text(fresh && s.trained ? "Done for today" : s.workout).font(.headline).foregroundStyle(cream).lineLimit(2)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else { Text("Open GlowUp once to fill this in.").font(.subheadline).foregroundStyle(cream) }
        }.containerBackground(Color(red: 0.18, green: 0.08, blue: 0.20), for: .widget)
    }
}
@main
struct GlowUpWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "glowup", provider: GlowProvider()) { GlowWidgetView(entry: $0) }
            .configurationDisplayName("GlowUp").description("Today's idea, next workout and your week.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
