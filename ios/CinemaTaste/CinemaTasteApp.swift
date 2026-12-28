import SwiftUI

@main
struct CinemaTasteApp: App {
    @StateObject private var journal = Journal()

    /// The phone's own look; the UI tests ask for the dark one by name.
    private static var look: ColorScheme? {
        #if DEBUG
        if ProcessInfo.processInfo.environment["TASTE_DARK"] != nil { return .dark }
        #endif
        return nil
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(journal)
                .environment(\.layoutDirection, Lang.isArabic ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: Lang.isArabic ? "ar_SA@numbers=latn;calendar=gregorian" : "en_US"))
                .preferredColorScheme(Self.look)
                .tint(Look.goldText)
                .foregroundStyle(Look.ink)
        }
    }
}

struct RootView: View {
    @StateObject private var way = Way()

    var body: some View {
        TabView(selection: $way.tab) {
            page(TonightView(), tr("Tonight", "الليلة"), "popcorn.fill", .home)
            page(ListsView(), tr("My lists", "قوائمي"), "bookmark.fill", .lists)
            page(DiscoverView(), tr("Discover", "اكتشف"), "sparkle.magnifyingglass", .discover)
            page(WatchedView(), tr("Watched", "شاهدته"), "star.fill", .watched)
            page(MoreView(), tr("More", "المزيد"), "ellipsis.circle.fill", .more)
        }
        .overlay(alignment: .bottom) {
            if let said = way.said {
                HStack {
                    Text(said.text).font(.subheadline.weight(.semibold)).foregroundStyle(Look.page)
                    Spacer()
                    Button(tr("Undo", "تراجع")) { said.undo(); withAnimation { way.said = nil } }
                        .font(.subheadline.weight(.bold)).foregroundStyle(Look.pair(0xE0AB4F, 0x04060D)).frame(minHeight: 44)
                }
                .padding(.horizontal, 16)
                .background(Look.pair(0x1B1A17, 0xEEF4FD), in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 16).padding(.bottom, 62)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environmentObject(way)
    }

    private func page(_ view: some View, _ title: String, _ symbol: String, _ tab: AppTab) -> some View {
        NavigationStack { view.background(Look.page) }
            .toolbarBackground(Look.card, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .tabItem { Label(title, systemImage: symbol) }.tag(tab)
    }
}

// MARK: - Tonight

struct TonightView: View {
    @EnvironmentObject private var journal: Journal
    @EnvironmentObject private var way: Way

    var body: some View {
        let p = journal.profile()
        let queue = journal.ranked(journal.shelf(.queue), p)
        let candidates = journal.ranked(journal.shelf(.watchlist), p)
        let next = queue + candidates
        let seasons = journal.titles.filter(\.newSeason)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if journal.titles.isEmpty {
                    EmptyCard(symbol: "star.fill", title: tr("Start with what you've seen", "ابدأ بما شاهدته"),
                              text: tr("Rate a few films or series, and the app shows what fits you and why.", "قيّم بضعة أفلام أو مسلسلات، فيعرض لك التطبيق ما يناسبك ولماذا."),
                              button: tr("Rate titles", "قيّم أعمالًا")) { way.tab = .discover }
                }
                if let top = next.first {
                    NavigationLink { TitleDetailView(start: top) } label: { hero(top, p, queued: !queue.isEmpty) }.buttonStyle(.plain)
                }
                if !journal.titles.isEmpty {
                    HStack(spacing: 8) {
                        counter(tr("To watch", "للمشاهدة"), queue.count) { way.list = .queue; way.tab = .lists }
                        counter(tr("Considering", "قيد النظر"), candidates.count) { way.list = .watchlist; way.tab = .lists }
                        counter(tr("Watched", "شاهدته"), journal.shelf(.watched).count) { way.tab = .watched }
                    }
                }
                if next.count > 1 {
                    Heading(title: tr("After it", "وبعده"), action: tr("My lists", "قوائمي")) { way.tab = .lists }
                    VStack(spacing: 0) { ForEach(next.dropFirst().prefix(4)) { TitleLink(title: $0, profile: p) } }
                }
                if !seasons.isEmpty {
                    Heading(title: tr("New seasons you haven't watched", "مواسم جديدة لم تشاهدها"))
                    VStack(spacing: 0) { ForEach(seasons) { TitleLink(title: $0, profile: p, showsScore: false) } }
                }
                if next.isEmpty {
                    Heading(title: p.rated == 0 ? tr("Have you seen any of these?", "هل شاهدت شيئًا من هذه؟") : tr("Fits you, from the app's list", "يناسبك، من قائمة التطبيق"),
                            action: tr("Discover", "اكتشف")) { way.tab = .discover }
                    VStack(spacing: 0) {
                        ForEach(journal.ranked(Picks.all.filter { journal.known($0) == nil }, p).prefix(4)) { TitleLink(title: $0, profile: p) }
                    }
                }
                if !p.loved.isEmpty {
                    Heading(title: tr("You loved", "أحببته"), action: tr("All", "الكل")) { way.tab = .watched }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(p.loved.prefix(8)) { t in
                                NavigationLink { TitleDetailView(start: t) } label: {
                                    VStack(alignment: .leading, spacing: 5) {
                                        Poster(title: t, width: 96)
                                        Stars(value: t.rating, size: 11)
                                    }
                                }
                                .buttonStyle(.plain).accessibilityLabel(t.name)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .navigationTitle(tr("Tonight", "الليلة"))
    }

    private func hero(_ t: Title, _ p: TasteProfile, queued: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Poster(title: t, width: 112)
            VStack(alignment: .leading, spacing: 6) {
                Text(queued ? tr("First on your list", "الأول في قائمتك") : tr("Best of what you're considering", "أفضل ما تنظر فيه")).font(.footnote.weight(.semibold)).foregroundStyle(Look.goldText)
                Text(t.name).font(.title3.bold()).lineLimit(3)
                Text(metaLine(t)).font(.footnote).foregroundStyle(Look.dim)
                if !t.synopsis.isEmpty { Text(t.synopsis).font(.footnote).lineLimit(3) }
                if let score = journal.shownScore(t, p) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(score)).font(.system(size: 28, weight: .heavy, design: .rounded)).foregroundStyle(score >= 70 ? Look.good : score >= 45 ? Look.goldText : Look.bad)
                        Text(tr("of 100, fits you", "من 100، يناسبك")).font(.footnote).foregroundStyle(Look.dim)
                    }
                }
            }
            .multilineTextAlignment(.leading)
        }
        .card()
    }

    private func counter(_ label: String, _ n: Int, _ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            VStack(spacing: 2) {
                Text(String(n)).font(.title2.bold()).monospacedDigit()
                Text(label).font(.footnote).foregroundStyle(Look.dim).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).card(10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Lists

enum Kind: Hashable { case all, films, series
    func has(_ t: Title) -> Bool { self == .all || (self == .series) == t.series }
}

struct KindChips: View {
    @Binding var kind: Kind

    var body: some View {
        HStack(spacing: 8) {
            Chip(label: tr("All", "الكل"), selected: kind == .all) { kind = .all }
            Chip(label: tr("Films", "أفلام"), selected: kind == .films) { kind = .films }
            Chip(label: tr("Series", "مسلسلات"), selected: kind == .series) { kind = .series }
        }
    }
}

struct ListsView: View {
    @EnvironmentObject private var journal: Journal
    @EnvironmentObject private var way: Way
    @State private var kind: Kind = .all
    @State private var adding = false

    var body: some View {
        let p = journal.profile()
        let all = journal.shelf(way.list)
        let list = journal.ranked(all.filter(kind.has), p)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Segments(items: [(Shelf.queue, tr("To watch", "للمشاهدة") + " \(journal.shelf(.queue).count)"),
                                 (Shelf.watchlist, tr("Considering", "قيد النظر") + " \(journal.shelf(.watchlist).count)")], chosen: $way.list)
                Text(way.list == .queue ? tr("What you decided to watch, best fit first.", "ما قررت مشاهدته، والأنسب لك أولًا.")
                                        : tr("What you're not sure about yet: see how it fits, then decide.", "ما لم تقرره بعد: انظر كم يناسبك ثم قرر."))
                    .font(.footnote).foregroundStyle(Look.dim)
                if all.isEmpty {
                    EmptyCard(symbol: "bookmark.fill", title: tr("Nothing here yet", "لا شيء هنا بعد"),
                              text: tr("Pick from Discover, or add a title by hand with +.", "اختر من «اكتشف»، أو أضف عملًا بنفسك من +."),
                              button: tr("Open Discover", "افتح «اكتشف»")) { way.tab = .discover }
                } else {
                    KindChips(kind: $kind)
                    VStack(spacing: 0) { ForEach(list) { TitleLink(title: $0, profile: p) } }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .navigationTitle(tr("My lists", "قوائمي"))
        .toolbar { Button { adding = true } label: { Label(tr("Add a title", "إضافة عمل"), systemImage: "plus") } }
        .sheet(isPresented: $adding) { TitleEditor(start: Title(name: "", shelf: way.list)) }
    }
}

// MARK: - Watched

struct WatchedView: View {
    private enum Part: Hashable { case watched, archive }

    @EnvironmentObject private var journal: Journal
    @State private var part: Part = .watched
    @State private var kind: Kind = .all
    @State private var adding = false

    var body: some View {
        let p = journal.profile()
        let all = journal.shelf(part == .watched ? .watched : .archive)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Segments(items: [(Part.watched, tr("Watched", "شاهدته") + " \(journal.shelf(.watched).count)"),
                                 (Part.archive, tr("Archive", "الأرشيف") + " \(journal.shelf(.archive).count)")], chosen: $part)
                if all.isEmpty {
                    if part == .watched {
                        EmptyCard(symbol: "star.fill", title: tr("Rate what you have watched", "قيّم ما شاهدته"),
                                  text: tr("Every title you rate teaches the app your taste.", "كل عمل تقيّمه يعلّم التطبيق ذائقتك."),
                                  button: tr("Add what I watched", "أضف ما شاهدته")) { adding = true }
                    } else {
                        EmptyCard(symbol: "archivebox.fill", title: tr("The archive is empty", "الأرشيف خالٍ"), text: tr("What you set aside waits here.", "ما تضعه جانبًا ينتظر هنا."))
                    }
                } else {
                    KindChips(kind: $kind)
                    VStack(spacing: 0) { ForEach(all.filter(kind.has)) { TitleLink(title: $0, profile: p, showsScore: part == .archive) } }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .navigationTitle(tr("Watched", "شاهدته"))
        .toolbar { Button { adding = true } label: { Label(tr("I watched…", "شاهدت…"), systemImage: "plus") } }
        .sheet(isPresented: $adding) { TitleEditor(start: Title(name: "", shelf: .watched)) }
    }
}
