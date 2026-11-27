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
    }

    func shelf(_ s: Shelf) -> [Title] { titles.filter { $0.shelf == s }.sorted { $0.added > $1.added } }

    func title(id: String) -> Title? { titles.first { $0.id == id } }
    func contains(_ t: Title) -> Bool { titles.contains { $0.id == t.id } }
    func byTmdb(_ id: Int?, series: Bool) -> Title? {
        guard let id else { return nil }
        return titles.first { $0.tmdbId == id && $0.series == series }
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
            if !v.isEmpty { p.genre[g] = average(v) }
        }
        for l in Lens.allCases {
            let v = w.compactMap { $0.lens(l) }.map { Double($0 - 3) / 2 }
            if !v.isEmpty { p.lens[l] = average(v) }
        }
        p.loved = w.filter { $0.rating >= 4 }.sorted { $0.rating > $1.rating }
        p.disliked = w.filter { $0.rating <= 2 }
        return p
    }

    /// 0..100 fit of a title from its genres alone: 50 is neutral, unknown genres stay neutral.
    func ruleScore(_ t: Title, _ p: TasteProfile) -> Int {
        let known = t.genres.compactMap { p.genre[$0] }
        if known.isEmpty { return 50 }
        return min(max(Int((50 + 50 * average(known)).rounded()), 0), 100)
    }

    func score(_ t: Title, _ p: TasteProfile) -> Int { t.fit ?? ruleScore(t, p) }

    func exportJSON() -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? e.encode(JournalFile(settings: settings, titles: titles))) ?? Data()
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
