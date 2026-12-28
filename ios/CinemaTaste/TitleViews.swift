import SwiftUI

struct TitleDetailView: View {
    @EnvironmentObject private var journal: Journal
    @EnvironmentObject private var way: Way
    @Environment(\.dismiss) private var dismiss
    let start: Title
    /// Details fetched for a title that is not in the journal yet.
    @State private var fetched: Title?
    @State private var editing: Title?

    var body: some View {
        let mine = journal.known(start)
        let t = mine ?? fetched ?? start
        let p = journal.profile()
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 14) {
                    Poster(title: t, width: 118)
                    VStack(alignment: .leading, spacing: 7) {
                        Text(t.name).font(.title2.bold())
                        Text(metaLine(t)).font(.subheadline).foregroundStyle(Look.dim)
                        if t.watched && t.rating > 0 { Stars(value: t.rating, size: 19) }
                        if let mine { Pill(text: shelfName(mine.shelf), color: Look.goldText) }
                        if t.inLibrary { Pill(text: tr("In your library", "في مكتبتك"), color: Look.good) }
                    }
                }
                if !t.synopsis.isEmpty { Text(t.synopsis).font(.body).lineSpacing(3) }
                actions(t, saved: mine != nil)
                if !t.watched { why(t, p) }
                if t.series && t.seasons > 0 && mine != nil { seasons(t) }
                if !t.lenses.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tr("What mattered", "ما الذي أثّر فيك")).font(.headline)
                        ForEach(Lens.allCases) { l in
                            if let v = t.lens(l) { HStack { Text(l.label).font(.subheadline); Spacer(); Stars(value: v, size: 15) } }
                        }
                    }
                    .card()
                }
                if !t.note.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(tr("Your note", "ملاحظتك")).font(.headline)
                        Text(t.note).font(.subheadline)
                    }
                    .card()
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Look.page)
        .navigationTitle(t.series ? tr("Series", "مسلسل") : tr("Film", "فيلم"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let mine {
                Menu {
                    Button { editing = mine } label: { Label(tr("Edit", "تعديل"), systemImage: "pencil") }
                    Button(role: .destructive) {
                        journal.remove(mine)
                        way.say(tr("Deleted", "حُذف")) { journal.restore(mine.id, mine) }
                        dismiss()
                    } label: { Label(tr("Delete", "حذف"), systemImage: "trash") }
                } label: { Label(tr("More actions", "إجراءات"), systemImage: "ellipsis") }
            }
        }
        .sheet(item: $editing) { TitleEditor(start: $0) }
        .task(id: start.id) { await loadDetails() }
    }

    // MARK: Actions: the likely one in gold, the others beside each other under it

    @ViewBuilder private func actions(_ t: Title, saved: Bool) -> some View {
        let shelf: Shelf? = saved ? t.shelf : nil
        VStack(spacing: 8) {
            switch shelf {
            case nil:
                move(t, .queue, tr("I want to watch it", "أريد مشاهدته"), main: true)
                HStack(spacing: 8) { move(t, .watchlist, tr("Consider it", "قيد النظر")); rate(t, tr("I watched it", "شاهدته")) }
            case .watchlist:
                move(t, .queue, tr("I want to watch it", "أريد مشاهدته"), main: true)
                HStack(spacing: 8) { rate(t, tr("I watched it", "شاهدته")); move(t, .archive, tr("Not for me", "لا يناسبني")) }
            case .queue:
                rate(t, tr("I watched it", "شاهدته"), main: true)
                HStack(spacing: 8) { move(t, .watchlist, tr("Not sure yet", "لست متأكدًا")); move(t, .archive, tr("Not for me", "لا يناسبني")) }
            case .watched:
                HStack(spacing: 8) { rate(t, tr("Change my rating", "غيّر تقييمي")); move(t, .archive, tr("Archive", "أرشفة")) }
            case .archive:
                move(t, .watchlist, tr("Bring it back", "أعده للنظر"), main: true)
                rate(t, tr("I watched it", "شاهدته"))
            }
        }
    }

    private func move(_ t: Title, _ s: Shelf, _ label: String, main: Bool = false) -> some View {
        Button(label) { way.move(t, to: s, in: journal) }.buttonStyle(MainButton(quiet: !main))
    }

    private func rate(_ t: Title, _ label: String, main: Bool = false) -> some View {
        Button(label) { var n = t; if !n.watched { n.shelf = .watched; n.added = Day.today }; editing = n }.buttonStyle(MainButton(quiet: !main))
    }

    @ViewBuilder private func why(_ t: Title, _ p: TasteProfile) -> some View {
        let reasons = Reason.of(t, p)
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr("How it fits you", "كم يناسبك")).font(.headline)
                Spacer()
                if let s = journal.shownScore(t, p) {
                    Text(String(s)).font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(s >= 70 ? Look.good : s >= 45 ? Look.goldText : Look.bad)
                    Text(tr("of 100", "من 100")).font(.footnote).foregroundStyle(Look.dim)
                }
            }
            if reasons.isEmpty {
                Text(tr("Rate a title that shares a genre with this one, and the number appears here with its reasons.", "قيّم عملًا من تصنيف هذا العمل، فيظهر الرقم هنا بأسبابه.")).font(.subheadline).foregroundStyle(Look.dim)
            }
            ForEach(reasons) { r in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: r.helps ? "arrow.up.circle.fill" : "arrow.down.circle.fill").foregroundStyle(r.helps ? Look.good : Look.bad)
                    Text(r.text).font(.subheadline)
                }
            }
            if !reasons.isEmpty { Text(tr("Worked out on the phone from your own ratings.", "محسوب في الجوال من تقييماتك أنت.")).font(.footnote).foregroundStyle(Look.dim) }
        }
        .card()
    }

    private func seasons(_ t: Title) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("Seasons", "المواسم")).font(.headline)
                Text(Lang.isArabic ? "شاهدت \(t.seasonsWatched) من \(t.seasons)" : "Watched \(t.seasonsWatched) of \(t.seasons)").font(.subheadline).foregroundStyle(Look.dim)
            }
            Spacer()
            Stepper("", value: Binding(get: { t.seasonsWatched }, set: { var c = t; c.seasonsWatched = $0; journal.upsert(c) }), in: 0...max(t.seasons, t.seasonsWatched))
                .labelsHidden().accessibilityIdentifier("seasons")
        }
        .card()
    }

    private func loadDetails() async {
        let key = journal.settings.tmdbKey
        let title = journal.known(start) ?? start
        guard !key.isEmpty, title.tmdbId == nil || title.genres.isEmpty || title.series else { return }
        guard let same = try? await Catalog.matched(key: key, title), let full = try? await Catalog.details(key: key, same), full != title else { return }
        // The user may have acted while the details were coming: only what was fetched is written over.
        if var now = journal.known(start) {
            now.tmdbId = full.tmdbId; now.poster = full.poster; now.score = full.score
            now.seasons = max(full.seasons, now.seasons)
            if now.genres.isEmpty { now.genres = full.genres }
            if now.synopsis.isEmpty { now.synopsis = full.synopsis }
            journal.upsert(now)
        } else { fetched = full }
    }
}

func shelfName(_ s: Shelf) -> String {
    switch s {
    case .queue: return tr("To watch", "للمشاهدة")
    case .watchlist: return tr("Considering", "قيد النظر")
    case .watched: return tr("Watched", "شاهدته")
    case .archive: return tr("Archive", "الأرشيف")
    }
}

struct TitleEditor: View {
    @EnvironmentObject private var journal: Journal
    @Environment(\.dismiss) private var dismiss
    let start: Title

    @State private var name = ""
    @State private var year = ""
    @State private var series = false
    @State private var rating = 0
    @State private var lenses: [String: Int] = [:]
    @State private var genres: [String] = []
    @State private var synopsis = ""
    @State private var note = ""
    @State private var prepared = false

    private var watched: Bool { start.shelf == .watched }
    private var valid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && (!watched || rating > 0) }

    var body: some View {
        NavigationStack {
            Form {
                if watched {
                    Section(tr("Your rating", "تقييمك")) {
                        Stars(value: rating, size: 30) { rating = $0 }.frame(maxWidth: .infinity)
                    }
                    .listRowBackground(Look.card)
                }
                Section {
                    TextField(tr("Title", "العنوان"), text: $name)
                    TextField(tr("Year", "السنة"), text: $year).keyboardType(.numberPad)
                        .onChange(of: year) { year = String(year.filter(\.isNumber).prefix(4)) }
                    Segments(items: [(false, tr("Film", "فيلم")), (true, tr("Series", "مسلسل"))], chosen: $series)
                }
                .listRowBackground(Look.card)
                Section(tr("Genres", "التصنيفات")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 6) {
                        ForEach(allGenres, id: \.self) { g in
                            Chip(label: genreLabel(g), selected: genres.contains(g)) {
                                if let i = genres.firstIndex(of: g) { genres.remove(at: i) } else { genres.append(g) }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Look.card)
                if watched {
                    Section(tr("What mattered (optional)", "ما الذي أثّر فيك (اختياري)")) {
                        ForEach(Lens.allCases) { l in
                            HStack {
                                Text(l.label).font(.subheadline)
                                Spacer()
                                Stars(value: lenses[l.rawValue] ?? 0, size: 19) { v in
                                    if lenses[l.rawValue] == v { lenses[l.rawValue] = nil } else { lenses[l.rawValue] = v }
                                }
                            }
                        }
                    }
                    .listRowBackground(Look.card)
                }
                Section {
                    if watched {
                        TextField(tr("Your note (why you liked it or not)", "ملاحظتك (لماذا أعجبك أو لم يعجبك)"), text: $note, axis: .vertical)
                            .lineLimit(2...6)
                    } else {
                        TextField(tr("What is it about?", "عمّ يدور؟"), text: $synopsis, axis: .vertical)
                            .lineLimit(3...8)
                    }
                }
                .listRowBackground(Look.card)
            }
            .flat()
            .navigationTitle(watched ? tr("I watched…", "شاهدت…") : tr("Add a title", "إضافة عمل"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Cancel", "إلغاء")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Save", "حفظ")) {
                        var t = start
                        t.name = name.trimmingCharacters(in: .whitespaces)
                        t.year = Int(year)
                        t.series = series
                        t.rating = rating
                        t.lenses = lenses
                        t.genres = genres
                        t.synopsis = synopsis.trimmingCharacters(in: .whitespacesAndNewlines)
                        t.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        if watched && series && t.seasonsWatched == 0 { t.seasonsWatched = t.seasons }
                        journal.upsert(t)
                        dismiss()
                    }
                    .disabled(!valid)
                }
            }
            .onAppear {
                guard !prepared else { return }
                prepared = true
                name = start.name
                year = start.year.map { String($0) } ?? ""
                series = start.series
                rating = start.rating
                lenses = start.lenses
                genres = start.genres
                synopsis = start.synopsis
                note = start.note
            }
        }
        .environment(\.layoutDirection, Lang.isArabic ? .rightToLeft : .leftToRight)
        .foregroundStyle(Look.ink)
    }
}
