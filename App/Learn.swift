import SwiftUI

// MARK: Live feed

struct Headline: Codable, Identifiable, Hashable { let title, link, topic: String; let date: Date?; var id: String { link } }
struct Book: Codable, Identifiable, Hashable { let key, title, author: String; let year: Int; var id: String { key } }
struct Feed: Codable { var updated: Date?; var headlines: [Headline] = []; var books: [Book] = [] }

/// Pulls headlines (linked, never copied) and newly published books. The last result is kept for offline reading.
enum FeedLoader {
    static let sources = [("Fitness", "https://www.sciencedaily.com/rss/health_medicine/fitness.xml"),
                          ("Nutrition", "https://www.sciencedaily.com/rss/health_medicine/nutrition.xml"),
                          ("Psychology", "https://www.sciencedaily.com/rss/mind_brain/psychology.xml")]
    static var file: URL { URL.applicationSupportDirectory.appending(path: "GlowUp/feed.json") }
    static func cached() -> Feed { (try? JSONDecoder().decode(Feed.self, from: Data(contentsOf: file))) ?? Feed() }

    /// No cache and no cookies, so nothing piles up on the phone.
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.urlCache = nil; c.httpCookieStorage = nil; c.waitsForConnectivity = false
        c.timeoutIntervalForRequest = 8; c.timeoutIntervalForResource = 10
        c.httpAdditionalHeaders = ["User-Agent": "GlowUp/2.0 (personal app)"]
        return URLSession(configuration: c)
    }()
    static func get(_ url: URL) async -> Data? {
        guard let (d, resp) = try? await session.data(from: url), (resp as? HTTPURLResponse)?.statusCode == 200, d.count < 3_000_000 else { return nil }
        return d
    }
    enum Pack { case file(Data, String?), unchanged, missing; var reached: Bool { if case .missing = self { false } else { true } } }
    /// Asks only for a newer pack; if yours is current, the answer is a few bytes.
    static func contentPack(_ address: String) async -> Pack {
        guard let url = URL(string: address), url.scheme == "https" else { return .missing }
        var q = URLRequest(url: url)
        if let tag = UserDefaults.standard.string(forKey: "contentTag") { q.setValue(tag, forHTTPHeaderField: "If-None-Match") }
        guard let (d, resp) = try? await session.data(for: q), let h = resp as? HTTPURLResponse else { return .missing }
        return h.statusCode == 200 ? .file(d, h.value(forHTTPHeaderField: "ETag")) : h.statusCode == 304 ? .unchanged : .missing
    }
    static func bookURL(year: Int, sorted: Bool) -> URL {
        var c = URLComponents(string: "https://openlibrary.org/search.json")!
        c.queryItems = [.init(name: "q", value: "subject:\"self-help\" first_publish_year:[\(year - 1) TO \(year)] language:eng"),
                        .init(name: "fields", value: "key,title,author_name,first_publish_year"), .init(name: "limit", value: "20")]
            + (sorted ? [.init(name: "sort", value: "readinglog")] : [])
        return c.url!
    }
    /// Each source fails on its own; whatever loads replaces only its own part.
    static func refresh(_ old: Feed) async -> (feed: Feed, ok: Int) {
        let year = Calendar(identifier: .gregorian).component(.year, from: .now)
        async let lists = withTaskGroup(of: [Headline].self) { g in
            for (topic, u) in sources { g.addTask { await get(URL(string: u)!).map { RSS.parse($0, topic: topic) } ?? [] } }
            return await g.reduce(into: [[Headline]]()) { if !$1.isEmpty { $0.append($1) } }
        }
        async let books: [Book] = get(bookURL(year: year, sorted: true)).map(parseBooks) ?? []
        let (l, b) = await (lists, books)
        var f = old
        if !l.isEmpty {
            var seen = Set<String>()
            f.headlines = Array(l.flatMap { $0.prefix(12) }.filter { seen.insert($0.link).inserted }.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }.prefix(36))
        }
        if !b.isEmpty { f.books = b }
        let ok = l.count + (b.isEmpty ? 0 : 1)
        if ok > 0 { f.updated = .now; try? JSONEncoder().encode(f).write(to: file, options: .atomic) }
        return (f, ok)
    }
    static func parseBooks(_ d: Data) -> [Book] {
        struct R: Decodable { struct D: Decodable { let key, title: String; let author_name: [String]?; let first_publish_year: Int? }; let docs: [D] }
        guard let r = try? JSONDecoder().decode(R.self, from: d) else { return [] }
        return r.docs.compactMap { b in b.author_name?.first.map { Book(key: b.key, title: b.title, author: $0, year: b.first_publish_year ?? 0) } }
    }
}

final class RSS: NSObject, XMLParserDelegate {
    private var out: [Headline] = [], text = "", item: [String: String]?
    private let topic: String
    private let dates: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"; return f }()
    private init(_ t: String) { topic = t }
    static func parse(_ d: Data, topic: String) -> [Headline] {
        let h = RSS(topic), p = XMLParser(data: d); p.delegate = h; p.shouldResolveExternalEntities = false
        p.parse(); return h.out
    }
    func parser(_ p: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) { text = ""; if e == "item" { item = [:] } }
    func parser(_ p: XMLParser, foundCharacters s: String) { text += s }
    func parser(_ p: XMLParser, foundCDATA d: Data) { text += String(decoding: d, as: UTF8.self) }
    func parser(_ p: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) {
        guard item != nil else { return }
        if e == "item" {
            if let t = item?["title"], !t.isEmpty, let l = item?["link"], l.hasPrefix("https://") { out.append(Headline(title: t, link: l, topic: topic, date: item?["pubDate"].flatMap(dates.date))) }
            item = nil
        } else { item?[e] = text.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
}

// MARK: Screens

struct LearnView: View {
    enum Section: String, CaseIterable { case today = "Today", looks = "Look better", hacks = "Hacks", fresh = "Fresh" }
    @Environment(Store.self) private var store
    @State private var section = Section.today
    @State private var demoLesson = CommandLine.arguments.contains("-lesson")
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    Picker("Section", selection: $section) { ForEach(Section.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented)
                    switch section {
                    case .today: today
                    case .looks: TipList(tips: store.content.glow).id("looks")
                    case .hacks: TipList(tips: store.content.hacks).id("hacks")
                    case .fresh: FreshView()
                    }
                }.padding(18)
            }.screen("Learn")
                .onAppear { if CommandLine.arguments.contains("-fresh") { section = .fresh } }
                .fullScreenCover(isPresented: $demoLesson) { if let l = store.lesson { LessonFlow(lesson: l) } }
        }
    }
    @ViewBuilder private var today: some View {
        if let l = store.lesson { LessonCard(lesson: l) }
        let streak = store.learnStreak
        if streak > 1 { Text("\(streak) days in a row with a lesson done").font(.headline).foregroundStyle(Theme.mint) }
        NavigationLink { LessonLibrary() } label: {
            HStack { Label("Lesson library", systemImage: "books.vertical.fill"); Spacer(); Text("\(store.state.learned.count) of \(store.content.lessons.count) done").foregroundStyle(Theme.muted); Image(systemName: "chevron.right").foregroundStyle(Theme.muted) }.foregroundStyle(Theme.cream).panel()
        }.buttonStyle(.plain)
        Text("Ideas are short summaries in our own words. If one hits, read the book. The author did the hard part.").font(.footnote).foregroundStyle(Theme.muted)
    }
}

struct LessonCard: View {
    @Environment(Store.self) private var store
    let lesson: Lesson
    let daily: Bool
    @State private var open = false
    init(lesson: Lesson, daily: Bool = true) { self.lesson = lesson; self.daily = daily }
    var body: some View {
        let done = store.lessonDoneToday, promised = store.today.promised
        VStack(alignment: .leading, spacing: 14) {
            Text(lesson.title).font(.system(.largeTitle, design: .serif, weight: .bold)).foregroundStyle(Theme.plum).fixedSize(horizontal: false, vertical: true)
            Text(lesson.idea).font(.system(.title3, design: .serif)).lineSpacing(4).foregroundStyle(Theme.plum)
            VStack(alignment: .leading, spacing: 6) { Text("Do this today").font(.subheadline.weight(.bold)); Text(lesson.action).font(.headline) }
                .foregroundStyle(Theme.plum).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Theme.mango, in: .rect(cornerRadius: 16))
            Text("From \(lesson.source), \(lesson.author)").font(.subheadline).foregroundStyle(Theme.plum.opacity(0.75))
            if daily {
                if done { Label("Done. You're a little sharper than yesterday.", systemImage: "checkmark.seal.fill").foregroundStyle(Theme.p.light ? Color(red: 0.55, green: 0.92, blue: 0.76) : Color(red: 0.02, green: 0.42, blue: 0.29)) }
                else {
                    if promised { Button("I did it") { withAnimation { store.completeLesson() } }.buttonStyle(BigButton(fill: Theme.mint)) }
                    else { Button("Start, about 5 minutes") { open = true }.buttonStyle(BigButton()) }
                    if promised { Text("We'll check in this evening.").font(.footnote).foregroundStyle(Theme.plum.opacity(0.75)) }
                }
            }
            if !daily || done {
                Text(lesson.example).foregroundStyle(Theme.plum)
                Text(lesson.reflect).font(.headline).foregroundStyle(Theme.p.light ? Color(red: 1, green: 0.72, blue: 0.58) : Color(red: 0.72, green: 0.16, blue: 0.12))
                if let n = store.state.notes[lesson.id], !n.isEmpty { Text("You wrote: \(n)").foregroundStyle(Theme.plum.opacity(0.75)) }
            }
            HStack {
                ListenButton(lessons: [lesson])
                let saved = store.state.saved.contains(lesson.id)
                Button(saved ? "Saved" : "Save", systemImage: saved ? "bookmark.fill" : "bookmark") { store.toggleSaved(lesson) }
                ShareLink(item: "\(lesson.title)\n\n\(lesson.idea)\n\nToday: \(lesson.action)\n\n(Idea from \(lesson.source), \(lesson.author))") { Label("Share", systemImage: "square.and.arrow.up") }
            }.buttonStyle(.bordered).tint(Theme.plum)
        }.panel(Theme.cream).sensoryFeedback(.success, trigger: done).fullScreenCover(isPresented: $open) { LessonFlow(lesson: lesson) }
    }
}

struct LessonLibrary: View {
    @Environment(Store.self) private var store
    @State private var topic = "All"
    @State private var q = ""
    var body: some View {
        let all = store.content.lessons
        let topics = ["All", "Saved"] + Set(all.map(\.topic)).sorted()
        let shown = all.filter { l in
            (topic == "All" || (topic == "Saved" ? store.state.saved.contains(l.id) : l.topic == topic))
                && (q.isEmpty || (l.title + " " + l.source + " " + l.author + " " + l.idea).localizedCaseInsensitiveContains(q)) }
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ScrollView(.horizontal) { HStack { ForEach(topics, id: \.self) { t in Button { topic = t } label: { Chip(text: t.capitalized, on: topic == t, color: Theme.coral) }.buttonStyle(.plain) } } }.scrollIndicators(.hidden)
                if shown.count > 1 { ListenButton(lessons: Array(shown.filter { !store.state.learned.contains($0.id) }.prefix(5)), title: "Listen to 5 on a walk").buttonStyle(.bordered) }
                if shown.isEmpty { Text(topic == "Saved" ? "Nothing saved yet. Tap Save on a lesson you like." : "No lesson matches that.").foregroundStyle(Theme.muted) }
                ForEach(shown) { l in
                    NavigationLink { ScrollView { LessonCard(lesson: l, daily: false).padding(18) }.screen("") } label: {
                        HStack { VStack(alignment: .leading, spacing: 4) { Text(l.title).font(.headline).foregroundStyle(Theme.cream); Text(l.source).font(.subheadline).foregroundStyle(Theme.muted) }; Spacer()
                            if store.state.learned.contains(l.id) { Image(systemName: "checkmark").foregroundStyle(Theme.mint).accessibilityLabel("Done") } }.panel()
                    }.buttonStyle(.plain)
                }
            }.padding(18)
        }.searchable(text: $q, prompt: "Idea, book or author").screen("Library")
    }
}

struct TipList: View {
    let tips: [Tip]
    @State private var tag = "All"
    var body: some View {
        let tags = ["All"] + tips.map(\.tag).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        let pick = tips[(Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0) % tips.count]
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) { Text("Try this today").font(.subheadline.weight(.bold)); Text(pick.title).font(.loud(.title2)); Text(pick.body) }.foregroundStyle(Theme.plum).panel(Theme.mango)
            ScrollView(.horizontal) { HStack { ForEach(tags, id: \.self) { t in Button { tag = t } label: { Chip(text: t, on: tag == t, color: Theme.coral) }.buttonStyle(.plain) } } }.scrollIndicators(.hidden)
            ForEach(tips.filter { tag == "All" || $0.tag == tag }) { t in
                VStack(alignment: .leading, spacing: 6) { Text(t.title).font(.headline).foregroundStyle(Theme.cream); Text(t.body).foregroundStyle(Theme.muted) }.panel()
            }
        }
    }
}

struct FreshView: View {
    @Environment(Store.self) private var store
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { Task { await store.getFresh() } } label: { if store.loadingFeed { ProgressView().tint(Theme.plum) } else { Label("Get fresh content", systemImage: "arrow.clockwise") } }
                .buttonStyle(BigButton()).disabled(store.loadingFeed)
            Text(store.feedStatus.isEmpty ? (store.feed.updated.map { "Last updated \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "Goes online only when you press this. Everything it brings stays readable offline.") : store.feedStatus).font(.subheadline).foregroundStyle(Theme.muted)
            if !store.feed.headlines.isEmpty {
                Text("New research").font(.loud(.title3)).foregroundStyle(Theme.cream)
                ForEach(store.feed.headlines) { h in if let u = URL(string: h.link) { Link(destination: u) { row(h.title, h.topic + (h.date.map { ", " + $0.formatted(.dateTime.day().month()) } ?? "")) } } }
                Text("Headlines from ScienceDaily. One study is a clue, not a rule, so don't change medicine or diet over a headline.").font(.footnote).foregroundStyle(Theme.muted)
            }
            if !store.feed.books.isEmpty {
                Text("New self-help books").font(.loud(.title3)).foregroundStyle(Theme.cream)
                ForEach(store.feed.books) { b in if let u = URL(string: "https://openlibrary.org" + b.key) { Link(destination: u) { row(b.title, "\(b.author), \(b.year)") } } }
                Text("From Open Library's catalogue. Some are new editions of classics. We haven't reviewed any of them.").font(.footnote).foregroundStyle(Theme.muted)
            }
        }
    }
    private func row(_ a: String, _ b: String) -> some View {
        HStack { VStack(alignment: .leading, spacing: 4) { Text(a).font(.headline).foregroundStyle(Theme.cream).multilineTextAlignment(.leading); Text(b).font(.subheadline).foregroundStyle(Theme.muted) }; Spacer(); Image(systemName: "arrow.up.right").foregroundStyle(Theme.muted) }.panel()
    }
}
