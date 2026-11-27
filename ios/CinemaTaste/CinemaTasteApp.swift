import SwiftUI

@main
struct CinemaTasteApp: App {
    @StateObject private var journal = Journal()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(journal)
                .environment(\.layoutDirection, Lang.isArabic ? .rightToLeft : .leftToRight)
                .tint(violet)
        }
    }
}

enum AppTab: Hashable { case home, lists, discover, watched, more }

struct RootView: View {
    @State private var tab: AppTab = .home

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView(tab: $tab) }
                .tabItem { Label(tr("Home", "الرئيسية"), systemImage: "house.fill") }.tag(AppTab.home)
            NavigationStack { ListsView() }
                .tabItem { Label(tr("My lists", "قوائمي"), systemImage: "bookmark") }.tag(AppTab.lists)
            NavigationStack { DiscoverView() }
                .tabItem { Label(tr("Discover", "اكتشف"), systemImage: "magnifyingglass") }.tag(AppTab.discover)
            NavigationStack { WatchedView() }
                .tabItem { Label(tr("Watched", "شاهدته"), systemImage: "film") }.tag(AppTab.watched)
            NavigationStack { MoreView() }
                .tabItem { Label(tr("More", "المزيد"), systemImage: "line.3.horizontal") }.tag(AppTab.more)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var journal: Journal
    @Binding var tab: AppTab

    var body: some View {
        let p = journal.profile()
        let queue = journal.shelf(.queue).sorted { journal.score($0, p) > journal.score($1, p) }
        let candidates = journal.shelf(.watchlist).sorted { journal.score($0, p) > journal.score($1, p) }
        let seasons = journal.titles.filter(\.newSeason)
        let loved = Array(p.loved.prefix(6))
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(tr("What fits you, from your own ratings", "ما يناسبك، من تقييماتك أنت")).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    counter(tr("Watched", "شاهدته"), journal.shelf(.watched).count)
                    counter(tr("To watch", "للمشاهدة"), queue.count)
                    counter(tr("Considering", "قيد النظر"), candidates.count)
                }
                SectionHeader(title: tr("Next to watch", "التالي للمشاهدة"), action: tr("Lists", "القوائم")) { tab = .lists }
                if queue.isEmpty && candidates.isEmpty {
                    Text(tr("Add titles from Discover or your lists.", "أضف أعمالًا من اكتشف أو قوائمك.")).foregroundStyle(.secondary)
                }
                ForEach(Array((queue + candidates).prefix(4))) { t in
                    NavigationLink { TitleDetailView(start: t) } label: { TitleRow(title: t, score: journal.score(t, p)) }
                        .buttonStyle(.plain)
                }
                if !seasons.isEmpty {
                    SectionHeader(title: tr("New seasons you haven't watched", "مواسم جديدة لم تشاهدها"))
                    ForEach(seasons) { t in
                        NavigationLink { TitleDetailView(start: t) } label: { TitleRow(title: t, score: nil) }.buttonStyle(.plain)
                    }
                }
                if !loved.isEmpty {
                    SectionHeader(title: tr("You loved", "أحببته"), action: tr("All", "الكل")) { tab = .watched }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(loved) { t in
                                NavigationLink { TitleDetailView(start: t) } label: {
                                    VStack(alignment: .leading) {
                                        Poster(title: t, width: 96, height: 140)
                                        Text(t.name).font(.caption).lineLimit(2).frame(width: 96, alignment: .leading)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tr("Tonight", "الليلة"))
    }

    private func counter(_ label: String, _ n: Int) -> some View {
        VStack(alignment: .leading) {
            Text("\(n)").font(.title2.bold())
            Text(label).font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct ListsView: View {
    @EnvironmentObject private var journal: Journal
    @State private var which: Shelf = .queue
    @State private var adding = false

    var body: some View {
        let p = journal.profile()
        let list = journal.shelf(which).sorted { journal.score($0, p) > journal.score($1, p) }
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                HStack {
                    Chip(label: tr("To watch", "قائمة المشاهدة") + " (\(journal.shelf(.queue).count))", selected: which == .queue) { which = .queue }
                    Chip(label: "Watchlist (\(journal.shelf(.watchlist).count))", selected: which == .watchlist) { which = .watchlist }
                }
                Text(which == .queue ? tr("Titles you accepted, ranked by fit.", "ما قبلته للمشاهدة، مرتبًا بالتطابق.")
                                     : tr("Candidates: check the fit, then accept or archive.", "مرشّحات: انظر التطابق ثم اقبل أو أرشف."))
                    .font(.caption).foregroundStyle(.secondary)
                if list.isEmpty {
                    Text(tr("Nothing here yet.", "لا شيء هنا بعد.")).foregroundStyle(.secondary).padding(.top, 20)
                }
                ForEach(list) { t in
                    NavigationLink { TitleDetailView(start: t) } label: { TitleRow(title: t, score: journal.score(t, p)) }
                        .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tr("My lists", "قوائمي"))
        .toolbar { Button { adding = true } label: { Label(tr("Add to watchlist", "إضافة إلى قائمتي"), systemImage: "plus") } }
        .sheet(isPresented: $adding) { TitleEditor(start: Title(name: "", shelf: .watchlist)) }
    }
}

struct DiscoverView: View {
    @EnvironmentObject private var journal: Journal
    @State private var query = ""
    @State private var results: [Title] = []
    @State private var trending: [Title] = []
    @State private var error: String?
    @State private var busy = false

    var body: some View {
        let key = journal.settings.tmdbKey
        let p = journal.profile()
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                if key.isEmpty {
                    Text(tr("Add your free TMDb API key in More › Settings to search titles with posters and see what's new. You can still add titles by hand.",
                            "أضف مفتاح TMDb المجاني من المزيد › الإعدادات لتبحث عن الأعمال بملصقاتها وترى الجديد. ويمكنك الإضافة يدويًا."))
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                } else {
                    if busy { ProgressView() }
                    if let error { Text(error).foregroundStyle(alertRed) }
                    ForEach(results, id: \.self) { t in row(journal.byTmdb(t.tmdbId, series: t.series) ?? t, p) }
                    if results.isEmpty && !trending.isEmpty {
                        SectionHeader(title: tr("New this week", "الأعمال الجديدة"))
                        ForEach(trending.sorted { journal.ruleScore($0, p) > journal.ruleScore($1, p) }, id: \.self) { t in
                            row(journal.byTmdb(t.tmdbId, series: t.series) ?? t, p)
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tr("Discover", "اكتشف"))
        .searchable(text: $query, prompt: tr("Search films and series", "ابحث عن فيلم أو مسلسل"))
        .onSubmit(of: .search) { Task { await search(key) } }
        .onChange(of: query) { if query.isEmpty { results = [] } }
        .task(id: key) {
            guard !key.isEmpty else { return }
            do { trending = try await Catalog.trending(key: key) } catch { self.error = error.localizedDescription }
        }
    }

    private func row(_ t: Title, _ p: TasteProfile) -> some View {
        NavigationLink { TitleDetailView(start: t) } label: { TitleRow(title: t, score: journal.score(t, p)) }
            .buttonStyle(.plain)
    }

    private func search(_ key: String) async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty, !q.isEmpty else { return }
        busy = true
        error = nil
        defer { busy = false }
        do { results = try await Catalog.search(key: key, query: q) } catch { self.error = error.localizedDescription }
    }
}

struct WatchedView: View {
    @EnvironmentObject private var journal: Journal
    @State private var which = 0
    @State private var adding = false

    var body: some View {
        let list: [Title] = which == 0 ? journal.shelf(.watched)
            : which == 1 ? journal.shelf(.watched).filter(\.series) : journal.shelf(.archive)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                HStack {
                    Chip(label: tr("Watched", "شاهدته"), selected: which == 0) { which = 0 }
                    Chip(label: tr("Series", "المسلسلات"), selected: which == 1) { which = 1 }
                    Chip(label: tr("Archive", "الأرشيف"), selected: which == 2) { which = 2 }
                }
                if list.isEmpty {
                    Text(tr("Rate what you have watched. Each title teaches the app your taste.",
                            "قيّم ما شاهدته، فكل عمل يعلّم التطبيق ذائقتك.")).foregroundStyle(.secondary)
                }
                ForEach(list) { t in
                    NavigationLink { TitleDetailView(start: t) } label: { TitleRow(title: t, score: nil) }.buttonStyle(.plain)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tr("Watched", "شاهدته"))
        .toolbar { Button { adding = true } label: { Label(tr("I watched…", "شاهدت…"), systemImage: "plus") } }
        .sheet(isPresented: $adding) { TitleEditor(start: Title(name: "", shelf: .watched)) }
    }
}
