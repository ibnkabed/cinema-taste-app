import SwiftUI

/// What to add next: the app's own list with no key, and every film and series on TMDb with the user's free key.
struct DiscoverView: View {
    @EnvironmentObject private var journal: Journal
    @FocusState private var typing: Bool
    @State private var query = ""
    @State private var results: [Title] = []
    @State private var searched = ""
    @State private var trending: [Title] = []
    @State private var error: String?
    @State private var busy = false
    @State private var kind: Kind = .all
    @State private var genre: String?

    var body: some View {
        let key = journal.settings.tmdbKey
        let p = journal.profile()
        let words = query.trimmingCharacters(in: .whitespaces)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                field(key)
                if let error { Text(error).font(.footnote).foregroundStyle(Look.bad) }
                if !words.isEmpty {
                    let own = (journal.titles + Picks.all.filter { journal.known($0) == nil }).filter { $0.name.localizedCaseInsensitiveContains(words) }
                    let found = searched == words ? results : []
                    rows(found.isEmpty ? own : found, p)
                    if busy { ProgressView().frame(maxWidth: .infinity) }
                    if !busy && found.isEmpty && own.isEmpty {
                        Text(key.isEmpty ? tr("Not in the app's list. Add your free TMDb key below, or add it by hand in My lists.", "ليس في قائمة التطبيق. أضف مفتاح TMDb المجاني من الأسفل، أو أضفه بنفسك من «قوائمي».")
                                         : tr("Press search on the keyboard to look on TMDb.", "اضغط بحث في لوحة المفاتيح للبحث في TMDb."))
                            .font(.subheadline).foregroundStyle(Look.dim).padding(.vertical, 12)
                    }
                    if key.isEmpty { keyRow }
                } else {
                    filters
                    if !trending.isEmpty {
                        Heading(title: tr("New this week", "الجديد هذا الأسبوع"), small: "TMDb")
                        rows(journal.ranked(trending.filter(shown), p), p)
                    }
                    Heading(title: p.rated == 0 ? tr("Worth your time", "تستحق وقتك") : tr("Suits you", "يناسبك"), small: tr("from the app's list", "من قائمة التطبيق"))
                    let picks = journal.ranked(Picks.all.filter { journal.known($0) == nil && shown($0) }, p)
                    if picks.isEmpty { Text(tr("Nothing left here with this filter.", "لم يبق شيء هنا بهذا الاختيار.")).font(.subheadline).foregroundStyle(Look.dim) }
                    rows(picks, p)
                    if key.isEmpty { keyRow }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle(tr("Discover", "اكتشف"))
        .task(id: key) {
            guard !key.isEmpty else { trending = []; return }
            do { trending = try await Catalog.trending(key: key); error = nil } catch { self.error = error.localizedDescription }
        }
    }

    private func field(_ key: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Look.dim)
            TextField(tr("Search films and series", "ابحث عن فيلم أو مسلسل"), text: $query)
                .focused($typing)
                .submitLabel(.search).autocorrectionDisabled()
                .onSubmit { Task { await search(key) } }
            if !query.isEmpty {
                Button { query = ""; typing = false } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Look.dim).frame(width: 36, height: 44) }
                    .accessibilityLabel(tr("Clear", "مسح"))
            }
        }
        .padding(.leading, 14).padding(.trailing, 6).frame(minHeight: 48)
        .background(Look.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Look.line))
        .onDisappear { typing = false }     // else the keyboard returns with the page and covers the tabs
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                KindChips(kind: $kind)
                Rectangle().fill(Look.line).frame(width: 1, height: 26)
                ForEach(allGenres, id: \.self) { g in Chip(label: genreLabel(g), selected: genre == g) { genre = genre == g ? nil : g } }
            }
        }
        .scrollClipDisabled()
    }

    private var keyRow: some View {
        NavigationLink { SettingsView() } label: {
            Rows { RowLine(symbol: "key.fill", title: tr("Search every film and series", "ابحث في كل الأفلام والمسلسلات"),
                           text: tr("With your own free TMDb key: posters, ratings and what's new", "بمفتاح TMDb المجاني الخاص بك: الملصقات والتقييمات والجديد"), first: true) }
        }
        .buttonStyle(.plain).padding(.top, 10)
    }

    private func shown(_ t: Title) -> Bool { kind.has(t) && (genre.map { t.genres.contains($0) } ?? true) }

    private func rows(_ list: [Title], _ p: TasteProfile) -> some View {
        VStack(spacing: 0) { ForEach(list, id: \.id) { t in TitleLink(title: journal.known(t) ?? t, profile: p) } }
    }

    private func search(_ key: String) async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty, !q.isEmpty else { return }
        busy = true
        error = nil
        defer { busy = false }
        do { results = try await Catalog.search(key: key, query: q); searched = q } catch { self.error = error.localizedDescription }
    }
}
