import SwiftUI

struct TitleDetailView: View {
    @EnvironmentObject private var journal: Journal
    @Environment(\.dismiss) private var dismiss
    let start: Title
    /// Details fetched for a title that is not in the journal yet.
    @State private var fetched: Title?
    @State private var editing: Title?

    private var t: Title { journal.title(id: start.id) ?? fetched ?? start }
    private var saved: Bool { journal.contains(start) }

    var body: some View {
        let p = journal.profile()
        let title = t
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 14) {
                    Poster(title: title, width: 110, height: 160)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title.name).font(.title3.bold())
                        Text((title.year.map { String($0) } ?? "") + " · " + (title.series ? tr("Series", "مسلسل") : tr("Film", "فيلم")))
                            .foregroundStyle(.secondary)
                        if !title.genres.isEmpty { Text(title.genres.joined(separator: ", ")).font(.footnote) }
                        if let s = title.score { Text("TMDb " + String(format: "%.1f", s) + "/10").font(.footnote) }
                        if title.inLibrary { Text("💾 " + tr("In your library", "في مكتبتك")).font(.footnote) }
                        HStack {
                            ScoreBadge(score: journal.score(title, p), size: 40)
                            Text(tr("From your genre ratings", "من تقييمك للتصنيفات")).font(.caption2)
                        }
                    }
                }
                if !title.synopsis.isEmpty { Text(title.synopsis) }
                if title.series && title.seasons > 0 {
                    Text(Lang.isArabic ? "المواسم: شاهدت \(title.seasonsWatched) من \(title.seasons)"
                                       : "Seasons: watched \(title.seasonsWatched) of \(title.seasons)").font(.headline)
                    HStack {
                        Button("−") { var c = title; c.seasonsWatched -= 1; journal.upsert(c) }
                            .buttonStyle(.bordered).disabled(title.seasonsWatched <= 0)
                        Button("+") { var c = title; c.seasonsWatched += 1; journal.upsert(c) }
                            .buttonStyle(.bordered).disabled(title.seasonsWatched >= title.seasons)
                    }
                }
                if !title.lenses.isEmpty {
                    Text(tr("What mattered", "ما الذي أثّر فيك")).font(.headline)
                    ForEach(Lens.allCases) { l in
                        if let v = title.lens(l) {
                            HStack { Text(l.label).font(.footnote).frame(width: 96, alignment: .leading); Stars(value: v, size: 14) }
                        }
                    }
                }
                if !title.note.isEmpty { Text(title.note).italic() }
                Text(tr("Move to", "انقل إلى")).font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        shelfChip(.queue, tr("To watch", "قائمة المشاهدة"), title)
                        shelfChip(.watchlist, "Watchlist", title)
                        shelfChip(.watched, tr("Watched", "شاهدته"), title)
                        shelfChip(.archive, tr("Archive", "الأرشيف"), title)
                    }
                }
                if saved {
                    HStack {
                        Button(tr("Edit", "تعديل")) { editing = title }.buttonStyle(.bordered)
                        Button(tr("Delete", "حذف"), role: .destructive) { journal.remove(title); dismiss() }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(tr("Title", "العمل"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { TitleEditor(start: $0) }
        .task(id: start.id) { await loadDetails() }
    }

    private func shelfChip(_ s: Shelf, _ label: String, _ title: Title) -> some View {
        Chip(label: label, selected: saved && title.shelf == s) {
            var n = title
            n.shelf = s
            n.added = Day.today
            journal.upsert(n)
            if s == .watched && n.rating == 0 { editing = n }
        }
    }

    private func loadDetails() async {
        let key = journal.settings.tmdbKey
        let title = t
        guard !key.isEmpty, title.tmdbId != nil, title.genres.isEmpty || (title.series && title.seasons == 0) else { return }
        guard let full = try? await Catalog.details(key: key, title) else { return }
        if journal.contains(start) { journal.upsert(full) } else { fetched = full }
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
                Section {
                    TextField(tr("Title", "العنوان"), text: $name)
                    TextField(tr("Year", "السنة"), text: $year).keyboardType(.numberPad)
                        .onChange(of: year) { year = String(year.filter(\.isNumber).prefix(4)) }
                    Picker("", selection: $series) {
                        Text(tr("Film", "فيلم")).tag(false)
                        Text(tr("Series", "مسلسل")).tag(true)
                    }
                    .pickerStyle(.segmented)
                }
                if watched {
                    Section(tr("Your rating", "تقييمك")) {
                        Stars(value: rating, size: 30) { rating = $0 }
                    }
                    Section(tr("What mattered", "ما الذي أثّر فيك")) {
                        ForEach(Lens.allCases) { l in
                            HStack {
                                Text(l.label).font(.footnote).frame(width: 96, alignment: .leading)
                                Stars(value: lenses[l.rawValue] ?? 0, size: 22) { v in
                                    if lenses[l.rawValue] == v { lenses[l.rawValue] = nil } else { lenses[l.rawValue] = v }
                                }
                            }
                        }
                    }
                }
                Section(tr("Genres", "التصنيفات")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 6)], spacing: 6) {
                        ForEach(allGenres, id: \.self) { g in
                            Chip(label: g, selected: genres.contains(g)) {
                                if let i = genres.firstIndex(of: g) { genres.remove(at: i) } else { genres.append(g) }
                            }
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
                Section {
                    if watched {
                        TextField(tr("Your note (why you liked it or not)", "ملاحظتك (لماذا أعجبك أو لم يعجبك)"), text: $note, axis: .vertical)
                            .lineLimit(2...6)
                    } else {
                        TextField(tr("What is it about? (paste a synopsis)", "عمّ يدور؟ (الصق نبذته)"), text: $synopsis, axis: .vertical)
                            .lineLimit(3...8)
                    }
                }
            }
            .navigationTitle(watched ? tr("I watched…", "شاهدت…") : tr("Add to watchlist", "إضافة إلى قائمتي"))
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
    }
}
