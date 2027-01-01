import Foundation
import WidgetKit
import AppIntents

/// The few values the widgets need. Shared through an App Group, which SideStore renames per Apple Account.
struct Snapshot: Codable, Equatable {
    var day = "", lesson = "", action = "", source = "", workout = "", phase = "", trained = false, week = 0, target = 3, streak = 0
    var water = 0, waterDay = "", progress = 0.0, theme = "sunset", protein = 0, proteinTarget = 0, challenge = "", level = ""
    var meals: [String] = []

    static let group = "group.org.gnugroup.glowup"
    /// Worked out once per launch.
    static let folder: URL? = {
        var names = (Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String]) ?? []
        names += profileGroups(); names.append(group)
        return names.lazy.compactMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }.first
    }()
    private static var file: URL? { folder?.appending(path: "snapshot.json") }
    private static var pendingFile: URL? { folder?.appending(path: "pending-water.json") }

    /// The signed profile is a plist wrapped in a signature; the plist part is readable text.
    private static func profileGroups() -> [String] {
        guard let u = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"), let d = try? Data(contentsOf: u),
              let a = d.range(of: Data("<?xml".utf8)), let b = d.range(of: Data("</plist>".utf8)), a.lowerBound < b.upperBound,
              let p = try? PropertyListSerialization.propertyList(from: d[a.lowerBound..<b.upperBound], format: nil) as? [String: Any] else { return [] }
        return (p["Entitlements"] as? [String: Any])?["com.apple.security.application-groups"] as? [String] ?? []
    }
    static func load() -> Snapshot? { file.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) } }
    private func write() { if let f = Self.file, let d = try? JSONEncoder().encode(self) { try? d.write(to: f, options: .atomic) } }
    /// Widgets redraw only when something they show has changed.
    func save() {
        guard Self.file != nil, self != Self.load() else { return }
        write(); WidgetCenter.shared.reloadAllTimelines()
    }

    // Glasses tapped on the widget wait here until the app opens.
    static func drinkFromWidget() {
        let today = key(.now)
        if var s = load() { s.water = (s.waterDay == today ? s.water : 0) + 1; s.waterDay = today; s.write() }
        if let f = pendingFile { try? JSONEncoder().encode([today: (pending()[today] ?? 0) + 1]).write(to: f, options: .atomic) }
    }
    private static func pending() -> [String: Int] { pendingFile.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) } ?? [:] }
    static func takePending() -> Int {
        let n = pending()[key(.now)] ?? 0
        if let f = pendingFile, FileManager.default.fileExists(atPath: f.path()) { try? FileManager.default.removeItem(at: f) }
        return n
    }
    static func key(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static let sample = Snapshot(day: key(.now), lesson: "Never miss twice", action: "If you skipped something yesterday, do a two-minute version now.", source: "Atomic Habits", workout: "Wingspan", phase: "V-Taper Season",
                                 week: 2, target: 3, streak: 4, water: 5, waterDay: key(.now), progress: 0.55, protein: 72, proteinTarget: 120, challenge: "12 workouts this month", level: "Main Character",
                                 meals: ["Masala omelette, 2 toast", "Rajma chawal, curd", "Roasted chana, chai", "Palak paneer, roti"])
}

struct WidgetDrinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Add a glass from the widget"
    static let isDiscoverable = false
    func perform() async throws -> some IntentResult { Snapshot.drinkFromWidget(); return .result() }
}
