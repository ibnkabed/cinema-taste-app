import SwiftUI

/// English or Arabic, following the phone's first language (the HUAWEI version does the same with its strings).
enum Lang {
    static let isArabic: Bool = (Locale.preferredLanguages.first ?? "en").hasPrefix("ar")
}

func tr(_ en: String, _ ar: String) -> String { Lang.isArabic ? ar : en }

let gold = Color(red: 0xF2 / 255, green: 0xB5 / 255, blue: 0x44 / 255)
let violet = Color(red: 0x5B / 255, green: 0x4B / 255, blue: 0xC4 / 255)
let alertRed = Color(red: 0xD6 / 255, green: 0x45 / 255, blue: 0x45 / 255)
let fitGreen = Color(red: 0x2E / 255, green: 0x9D / 255, blue: 0x63 / 255)

enum Day {
    static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static var today: String { formatter.string(from: Date()) }
}

/// The lenses a title is judged by. A user rates only the ones that mattered to them.
enum Lens: String, CaseIterable, Identifiable, Codable {
    case story = "STORY", characters = "CHARACTERS", pace = "PACE", atmosphere = "ATMOSPHERE", ending = "ENDING"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .story: return tr("Story", "القصة")
        case .characters: return tr("Characters", "الشخصيات")
        case .pace: return tr("Pace", "الإيقاع")
        case .atmosphere: return tr("Atmosphere", "الأجواء")
        case .ending: return tr("Ending", "النهاية")
        }
    }
}

let allGenres = ["Drama", "Thriller", "Crime", "Mystery", "Sci-Fi", "Fantasy", "Comedy", "Action",
                 "Romance", "Horror", "History", "War", "Documentary", "Animation", "Family", "Biography"]

/// Where a title sits: «Watchlist» holds candidates being considered, «قائمة المشاهدة» the ones accepted to watch
/// next, «شاهدته» what was watched and rated, and the archive what was set aside.
enum Shelf: String, Codable, CaseIterable {
    case watchlist = "WATCHLIST", queue = "QUEUE", watched = "WATCHED", archive = "ARCHIVE"
}

struct Title: Identifiable, Hashable, Codable {
    var id = UUID().uuidString
    var name: String
    var year: Int?
    var series = false
    var shelf: Shelf = .watchlist
    /// 1..5, only for watched titles.
    var rating = 0
    /// Lens raw value -> 1..5.
    var lenses: [String: Int] = [:]
    var genres: [String] = []
    var synopsis = ""
    var note = ""
    var added = Day.today
    var tmdbId: Int?
    var poster = ""
    /// Public rating 0..10 from TMDb, when known.
    var score: Double?
    /// Series only: seasons released and seasons watched.
    var seasons = 0
    var seasonsWatched = 0
    /// True when the title is in the user's own media library (Jellyfin).
    var inLibrary = false
    /// Kept from a journal made by the contest version (a model's measured fit); this app never writes it.
    var fit: Int?
    var lensFit: [String: Int] = [:]

    var watched: Bool { shelf == .watched }
    var newSeason: Bool { series && seasons > seasonsWatched && seasonsWatched > 0 }

    init(name: String, shelf: Shelf) { self.name = name; self.shelf = shelf }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = try c.decode(String.self, forKey: .name)
        year = try? c.decode(Int.self, forKey: .year)
        series = (try? c.decode(Bool.self, forKey: .series)) ?? false
        shelf = (try? c.decode(Shelf.self, forKey: .shelf)) ?? .watchlist
        rating = (try? c.decode(Int.self, forKey: .rating)) ?? 0
        lenses = (try? c.decode([String: Int].self, forKey: .lenses)) ?? [:]
        genres = (try? c.decode([String].self, forKey: .genres)) ?? []
        synopsis = (try? c.decode(String.self, forKey: .synopsis)) ?? ""
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        added = (try? c.decode(String.self, forKey: .added)) ?? Day.today
        tmdbId = try? c.decode(Int.self, forKey: .tmdbId)
        poster = (try? c.decode(String.self, forKey: .poster)) ?? ""
        score = try? c.decode(Double.self, forKey: .score)
        seasons = (try? c.decode(Int.self, forKey: .seasons)) ?? 0
        seasonsWatched = (try? c.decode(Int.self, forKey: .seasonsWatched)) ?? 0
        inLibrary = (try? c.decode(Bool.self, forKey: .inLibrary)) ?? false
        fit = try? c.decode(Int.self, forKey: .fit)
        lensFit = (try? c.decode([String: Int].self, forKey: .lensFit)) ?? [:]
    }

    func lens(_ l: Lens) -> Int? { lenses[l.rawValue] }
}

/// What the journal says about the user's taste, computed without any model.
struct TasteProfile {
    var genre: [String: Double] = [:]
    var lens: [Lens: Double] = [:]
    var loved: [Title] = []
    var disliked: [Title] = []
}

struct Settings: Codable, Equatable {
    var tmdbKey = ""
    var jellyfinUrl = ""
    var jellyfinKey = ""

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tmdbKey = (try? c.decode(String.self, forKey: .tmdbKey)) ?? ""
        jellyfinUrl = (try? c.decode(String.self, forKey: .jellyfinUrl)) ?? ""
        jellyfinKey = (try? c.decode(String.self, forKey: .jellyfinKey)) ?? ""
    }
}

func average(_ v: [Double]) -> Double { v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count) }
