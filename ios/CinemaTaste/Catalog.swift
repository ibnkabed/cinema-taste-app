import Foundation

/// Film and series data from TMDb with the user's own free API key (Settings), so no key ships inside the app.
/// And an optional link to the user's own Jellyfin server, to mark titles already in their library («مكتبتي»).
enum Catalog {
    private static let api = "https://api.themoviedb.org/3"
    static let images = "https://image.tmdb.org/t/p/w342"

    private static let genreIds: [Int: String] = [
        28: "Action", 10759: "Action", 16: "Animation", 35: "Comedy", 80: "Crime", 99: "Documentary", 18: "Drama",
        10751: "Family", 14: "Fantasy", 10765: "Sci-Fi", 36: "History", 27: "Horror", 9648: "Mystery",
        10749: "Romance", 878: "Sci-Fi", 53: "Thriller", 10752: "War", 10768: "War",
    ]

    enum CatalogError: LocalizedError {
        case http(Int)
        case badAddress
        var errorDescription: String? {
            switch self {
            case .http(let code): return "HTTP \(code)"
            case .badAddress: return tr("The address isn't valid", "العنوان غير صالح")
            }
        }
    }

    private static func get(_ url: URL, headers: [String: String] = [:]) async throws -> [String: Any] {
        var request = URLRequest(url: url, timeoutInterval: 20)
        for (k, v) in headers { request.setValue(v, forHTTPHeaderField: k) }
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw CatalogError.http(code) }
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    private static func url(_ path: String, key: String, _ extra: [URLQueryItem] = []) throws -> URL {
        guard var c = URLComponents(string: api + path) else { throw CatalogError.badAddress }
        c.queryItems = [URLQueryItem(name: "api_key", value: key),
                        URLQueryItem(name: "language", value: Lang.isArabic ? "ar" : "en-US")] + extra
        guard let u = c.url else { throw CatalogError.badAddress }
        return u
    }

    private static func toTitle(_ o: [String: Any], forceSeries: Bool? = nil) -> Title? {
        let type = o["media_type"] as? String ?? ""
        if forceSeries == nil && type != "tv" && type != "movie" { return nil }
        let series = forceSeries ?? (type == "tv")
        var name = o[series ? "name" : "title"] as? String ?? ""
        if name.isEmpty { name = o["original_title"] as? String ?? o["original_name"] as? String ?? "" }
        guard !name.isEmpty else { return nil }
        var t = Title(name: name, shelf: .watchlist)
        let date = o[series ? "first_air_date" : "release_date"] as? String ?? ""
        t.year = Int(date.prefix(4))
        t.series = series
        t.tmdbId = o["id"] as? Int
        t.synopsis = o["overview"] as? String ?? ""
        if let p = o["poster_path"] as? String, !p.isEmpty { t.poster = images + p }
        if let s = (o["vote_average"] as? NSNumber)?.doubleValue, s > 0 { t.score = s }
        var genres: [String] = []
        for id in o["genre_ids"] as? [Int] ?? [] {
            if let g = genreIds[id], !genres.contains(g) { genres.append(g) }
        }
        t.genres = genres
        return t
    }

    static func search(key: String, query: String) async throws -> [Title] {
        let j = try await get(url("/search/multi", key: key, [URLQueryItem(name: "query", value: query)]))
        let rows = j["results"] as? [[String: Any]] ?? []
        return Array(rows.compactMap { toTitle($0) }.prefix(20))
    }

    /// The same title on TMDb, for one added by hand or from the app's own list: it brings the poster and the rating.
    static func matched(key: String, _ t: Title) async throws -> Title {
        guard t.tmdbId == nil, let year = t.year else { return t }
        guard let hit = try await search(key: key, query: t.name).first(where: { $0.series == t.series && abs(($0.year ?? 0) - year) <= 1 }) else { return t }
        var out = t
        out.tmdbId = hit.tmdbId
        if out.poster.isEmpty { out.poster = hit.poster }
        out.score = hit.score
        if out.synopsis.isEmpty { out.synopsis = hit.synopsis }
        if out.genres.isEmpty { out.genres = hit.genres }
        return out
    }

    /// Details: genres by name and, for a series, the number of seasons released.
    static func details(key: String, _ t: Title) async throws -> Title {
        guard let id = t.tmdbId else { return t }
        let j = try await get(url("/\(t.series ? "tv" : "movie")/\(id)", key: key))
        var out = t
        var genres: [String] = []
        for g in j["genres"] as? [[String: Any]] ?? [] {
            if let id = g["id"] as? Int, let name = genreIds[id], !genres.contains(name) { genres.append(name) }
        }
        if !genres.isEmpty { out.genres = genres }
        if out.synopsis.isEmpty, let overview = j["overview"] as? String { out.synopsis = overview }
        if t.series { out.seasons = j["number_of_seasons"] as? Int ?? 0 }
        return out
    }

    /// «الأعمال الجديدة»: this week's trending films and series.
    static func trending(key: String) async throws -> [Title] {
        let j = try await get(url("/trending/all/week", key: key))
        return (j["results"] as? [[String: Any]] ?? []).compactMap { toTitle($0) }
    }

    /// TMDb ids of the films and series in the user's Jellyfin library.
    static func jellyfinTmdbIds(server: String, key: String) async throws -> Set<Int> {
        var base = server.trimmingCharacters(in: .whitespaces)
        while base.hasSuffix("/") { base.removeLast() }
        guard let u = URL(string: base + "/Items?Recursive=true&IncludeItemTypes=Movie,Series&Fields=ProviderIds") else {
            throw CatalogError.badAddress
        }
        let j = try await get(u, headers: ["X-Emby-Token": key])
        var ids = Set<Int>()
        for item in j["Items"] as? [[String: Any]] ?? [] {
            if let p = item["ProviderIds"] as? [String: Any], let s = p["Tmdb"] as? String, let id = Int(s) { ids.insert(id) }
        }
        return ids
    }
}
