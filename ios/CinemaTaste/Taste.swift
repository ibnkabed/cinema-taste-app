import SwiftUI

func genreLabel(_ g: String) -> String {
    guard Lang.isArabic else { return g }
    return ["Drama": "دراما", "Thriller": "إثارة", "Crime": "جريمة", "Mystery": "غموض", "Sci-Fi": "خيال علمي", "Fantasy": "فانتازيا",
            "Comedy": "كوميديا", "Action": "أكشن", "Romance": "رومانسي", "Horror": "رعب", "History": "تاريخي", "War": "حربي",
            "Documentary": "وثائقي", "Animation": "رسوم متحركة", "Family": "عائلي", "Biography": "سيرة"][g] ?? g
}

func genreList(_ g: [String]) -> String { g.prefix(3).map(genreLabel).joined(separator: tr(", ", "، ")) }

/// The sign and colour a genre gives a title that has no poster.
func genreSign(_ g: String?) -> (symbol: String, color: UInt32) {
    switch g {
    case "Drama": return ("theatermasks.fill", 0x6B4A7E)
    case "Thriller": return ("bolt.fill", 0x7A4A2C)
    case "Crime": return ("lock.fill", 0x4A5568)
    case "Mystery": return ("magnifyingglass", 0x3F4C8A)
    case "Sci-Fi": return ("sparkles", 0x23607E)
    case "Fantasy": return ("wand.and.stars", 0x5A4AA0)
    case "Comedy": return ("face.smiling.inverse", 0x8A6414)
    case "Action": return ("flame.fill", 0x94442A)
    case "Romance": return ("heart.fill", 0x93405E)
    case "Horror": return ("moon.stars.fill", 0x3A3350)
    case "History": return ("building.columns.fill", 0x6E5A36)
    case "War": return ("flag.fill", 0x55603A)
    case "Documentary": return ("globe.americas.fill", 0x2B6A5B)
    case "Animation": return ("paintpalette.fill", 0x2F6D93)
    case "Family": return ("figure.2.and.child.holdinghands", 0x3E7A4C)
    case "Biography": return ("person.text.rectangle.fill", 0x5C5270)
    default: return ("film.fill", 0x44506B)
    }
}

/// Films and series to start from, kept in the app (`shared/picks.json`), so Discover has content with no key.
enum Picks {
    private struct Pick: Decodable {
        let id, en, ar: String
        let year: Int
        let series: Bool
        let seasons: Int
        let genres: [String]
        let about_en, about_ar: String
    }

    static let all: [Title] = {
        guard let url = Bundle.main.url(forResource: "picks", withExtension: "json"), let data = try? Data(contentsOf: url),
              let picks = try? JSONDecoder().decode([Pick].self, from: data) else { return [] }
        return picks.map { p in
            var t = Title(name: tr(p.en, p.ar), shelf: .watchlist)
            t.id = p.id
            t.year = p.year
            t.series = p.series
            t.seasons = p.seasons
            t.genres = p.genres
            t.synopsis = tr(p.about_en, p.about_ar)
            return t
        }
    }()
}

/// Why a title got its number: each of its genres that the user has rated.
struct Reason: Identifiable {
    let genre: String
    /// 1..5
    let stars: Double
    let count: Int
    var id: String { genre }
    var helps: Bool { stars >= 3 }

    var text: String {
        let n = String(format: "%.1f", stars)
        let from = counted(count, "title", "titles", "عمل واحد", "عملين", "أعمال", "عملًا")
        return Lang.isArabic ? "\(genreLabel(genre)): متوسط تقييمك \(n) من 5، من \(from)" : "\(genre): you give it \(n) of 5 on average, from \(from)"
    }

    static func of(_ t: Title, _ p: TasteProfile) -> [Reason] {
        t.genres.compactMap { g in p.genre[g].map { Reason(genre: g, stars: 3 + 2 * $0, count: p.genreCount[g] ?? 0) } }.sorted { $0.stars > $1.stars }
    }
}

func counted(_ n: Int, _ one: String, _ many: String, _ ar1: String, _ ar2: String, _ arFew: String, _ arMany: String) -> String {
    guard Lang.isArabic else { return "\(n) \(n == 1 ? one : many)" }
    switch n {
    case 1: return ar1
    case 2: return ar2
    case 3...10: return "\(n) \(arFew)"
    default: return "\(n) \(arMany)"
    }
}

enum AppTab: Hashable { case home, lists, discover, watched, more }

/// Where the app stands, and the line shown after an action, with its undo.
@MainActor
final class Way: ObservableObject {
    struct Said: Equatable {
        let id = UUID()
        let text: String
        let undo: () -> Void
        static func == (a: Said, b: Said) -> Bool { a.id == b.id }
    }

    @Published var tab: AppTab = .home
    @Published var list: Shelf = .queue
    @Published var said: Said?

    func say(_ text: String, undo: @escaping () -> Void) {
        let s = Said(text: text, undo: undo)
        withAnimation { said = s }
        Task { try? await Task.sleep(for: .seconds(6)); if said == s { withAnimation { said = nil } } }
    }

    /// Moves a title to a shelf, adding it to the journal when it is new there.
    func move(_ t: Title, to shelf: Shelf, in journal: Journal) {
        let before = journal.title(id: t.id)
        var n = t
        n.shelf = shelf
        n.added = Day.today
        journal.upsert(n)
        say(movedText(shelf)) { journal.restore(t.id, before) }
    }

    private func movedText(_ s: Shelf) -> String {
        switch s {
        case .queue: return tr("Added to «To watch»", "أُضيف إلى «للمشاهدة»")
        case .watchlist: return tr("Added to «Considering»", "أُضيف إلى «قيد النظر»")
        case .watched: return tr("Moved to «Watched»", "نُقل إلى «شاهدته»")
        case .archive: return tr("Moved to the archive", "نُقل إلى الأرشيف")
        }
    }
}
