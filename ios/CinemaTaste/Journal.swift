import Foundation

/// The journal, on this phone only: `taste.json`, the same shape as the Android version's export (version 2).
@MainActor
final class Journal: ObservableObject {
    @Published private(set) var titles: [Title] = []
    @Published private(set) var settings = Settings()

    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("taste.json")

    private struct JournalFile: Codable {
        var version = 2
        var settings = Settings()
        var titles: [Title] = []

        init(settings: Settings, titles: [Title]) { self.settings = settings; self.titles = titles }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            version = (try? c.decode(Int.self, forKey: .version)) ?? 2
            settings = (try? c.decode(Settings.self, forKey: .settings)) ?? Settings()
            titles = (try? c.decode([Title].self, forKey: .titles)) ?? []
        }
    }

    init() {
        if let data = try? Data(contentsOf: file), let j = try? JSONDecoder().decode(JournalFile.self, from: data) {
            titles = j.titles
            settings = j.settings
        }
        #if DEBUG
        // The UI tests start from a filled journal: "pick-arrival:QUEUE:0, …", made of the app's own list.
        if let sample = ProcessInfo.processInfo.environment["TASTE_SAMPLE"] {
            titles = sample.split(separator: ",").compactMap { part in
                let f = part.split(separator: ":").map(String.init)
                guard f.count == 3, var t = Picks.all.first(where: { $0.id == f[0] }), let shelf = Shelf(rawValue: f[1]) else { return nil }
                t.shelf = shelf
                t.rating = Int(f[2]) ?? 0
                if shelf == .watched && t.series { t.seasonsWatched = max(t.seasons - 1, 1) }
                if t.rating == 5 { t.lenses = [Lens.story.rawValue: 5, Lens.atmosphere.rawValue: 5, Lens.pace.rawValue: 3] }
                return t
            }
            save()
        }
        #endif
    }

    func shelf(_ s: Shelf) -> [Title] { titles.filter { $0.shelf == s }.sorted { $0.added > $1.added } }

    func title(id: String) -> Title? { titles.first { $0.id == id } }
    func contains(_ t: Title) -> Bool { titles.contains { $0.id == t.id } }
    func byTmdb(_ id: Int?, series: Bool) -> Title? {
        guard let id else { return nil }
        return titles.first { $0.tmdbId == id && $0.series == series }
    }

    /// The journal's own copy of a title that came from a list or a search.
    func known(_ t: Title) -> Title? {
        title(id: t.id) ?? byTmdb(t.tmdbId, series: t.series)
            ?? titles.first { $0.series == t.series && $0.year != nil && $0.year == t.year && $0.name.caseInsensitiveCompare(t.name) == .orderedSame }
    }

    /// Puts a title back as it was before a change; nil means it was not in the journal.
    func restore(_ id: String, _ before: Title?) {
        if let before { upsert(before) } else { titles.removeAll { $0.id == id }; save() }
    }

    func upsert(_ t: Title) {
        if let i = titles.firstIndex(where: { $0.id == t.id }) { titles[i] = t } else { titles.append(t) }
        save()
    }
    func remove(_ t: Title) { titles.removeAll { $0.id == t.id }; save() }
    func clear() { titles = []; save() }
    func setSettings(_ s: Settings) { settings = s; save() }

    func profile() -> TasteProfile {
        let w = titles.filter { $0.watched && $0.rating > 0 }
        var p = TasteProfile()
        for g in allGenres {
            let v = w.filter { $0.genres.contains(g) }.map { Double($0.rating - 3) / 2 }
            if !v.isEmpty { p.genre[g] = average(v); p.genreCount[g] = v.count }
        }
        for l in Lens.allCases {
            let v = w.compactMap { $0.lens(l) }.map { Double($0 - 3) / 2 }
            if !v.isEmpty { p.lens[l] = average(v) }
        }
        p.loved = w.filter { $0.rating >= 4 }.sorted { $0.rating > $1.rating }
        p.rated = w.count
        p.mean = average(w.map { Double($0.rating) })
        return p
    }

    /// 0..100 fit of a title from its genres alone: 50 is neutral, unknown genres stay neutral.
    func ruleScore(_ t: Title, _ p: TasteProfile) -> Int {
        let known = t.genres.compactMap { p.genre[$0] }
        if known.isEmpty { return 50 }
        return min(max(Int((50 + 50 * average(known)).rounded()), 0), 100)
    }

    func score(_ t: Title, _ p: TasteProfile) -> Int { t.fit ?? ruleScore(t, p) }

    /// The number shown to the user: nothing while no rated title shares a genre with this one.
    func shownScore(_ t: Title, _ p: TasteProfile) -> Int? {
        t.fit ?? (t.genres.contains { p.genre[$0] != nil } ? ruleScore(t, p) : nil)
    }

    /// Best fit first, then the newest added.
    func ranked(_ list: [Title], _ p: TasteProfile) -> [Title] {
        list.sorted { (score($0, p), $0.added) > (score($1, p), $1.added) }
    }

    /// The backup file: every title, without the user's keys.
    func exportJSON() -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? e.encode(JournalFile(settings: Settings(), titles: titles))) ?? Data()
    }

    func importJSON(_ data: Data) throws {
        let j = try JSONDecoder().decode(JournalFile.self, from: data)
        titles = j.titles
        if !j.settings.tmdbKey.isEmpty || !j.settings.jellyfinUrl.isEmpty { settings = j.settings }
        save()
    }

    private func save() {
        try? JSONEncoder().encode(JournalFile(settings: settings, titles: titles)).write(to: file, options: .atomic)
    }
}
