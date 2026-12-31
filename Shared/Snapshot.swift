import Foundation
import WidgetKit

/// The few values the widget needs. Shared through an App Group, which SideStore renames per Apple Account.
struct Snapshot: Codable {
    var day = "", lesson = "", action = "", workout = "", trained = false, week = 0, target = 3, streak = 0, water = 0

    static let group = "group.org.gnugroup.glowup"
    static var file: URL? {
        var names = (Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String]) ?? []
        names += profileGroups()
        names.append(group)
        return names.lazy.compactMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }.first?.appending(path: "snapshot.json")
    }
    /// The signed profile is a plist wrapped in a signature; the plist part is readable text.
    private static func profileGroups() -> [String] {
        guard let u = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"), let d = try? Data(contentsOf: u),
              let a = d.range(of: Data("<?xml".utf8)), let b = d.range(of: Data("</plist>".utf8)), a.lowerBound < b.upperBound,
              let p = try? PropertyListSerialization.propertyList(from: d[a.lowerBound..<b.upperBound], format: nil) as? [String: Any] else { return [] }
        return (p["Entitlements"] as? [String: Any])?["com.apple.security.application-groups"] as? [String] ?? []
    }
    static func load() -> Snapshot? { file.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) } }
    func save() {
        guard let f = Self.file, let d = try? JSONEncoder().encode(self), d != (try? Data(contentsOf: f)) else { return }
        try? d.write(to: f, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }
    static func key(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
}
