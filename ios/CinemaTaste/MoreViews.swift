import SwiftUI
import UniformTypeIdentifiers

struct MoreView: View {
    var body: some View {
        ScrollView {
            Rows {
                NavigationLink { TasteView() } label: { RowLine(symbol: "chart.bar.fill", title: tr("My taste", "ذائقتي"), text: tr("What you rate highest, and lowest", "ما تعطيه أعلى تقييم وأدناه"), first: true) }
                NavigationLink { SettingsView() } label: { RowLine(symbol: "key.fill", title: tr("TMDb and my library", "TMDb ومكتبتي"), text: tr("Your free key, and Jellyfin if you have it", "مفتاحك المجاني، وJellyfin إن كان لديك")) }
                Button { UIApplication.shared.open(Support.url) } label: { RowLine(symbol: "text.bubble.fill", title: tr("Support", "الدعم الفني"), text: tr("Report a problem or ask a question", "بلّغ عن مشكلة أو اسأل سؤالًا")) }
                NavigationLink { AboutView() } label: { RowLine(symbol: "info.circle.fill", title: tr("About and data", "عن التطبيق والبيانات"), text: tr("Backup, import, delete, source code", "نسخة محفوظة، واستيراد، وحذف، والكود")) }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
        }
        .navigationTitle(tr("More", "المزيد"))
    }
}

struct TasteView: View {
    @EnvironmentObject private var journal: Journal
    @EnvironmentObject private var way: Way

    var body: some View {
        let p = journal.profile()
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if p.rated == 0 {
                    EmptyCard(symbol: "chart.bar.fill", title: tr("Your taste appears here", "هنا تظهر ذائقتك"), text: tr("Rate a few titles to see it.", "قيّم بضعة أعمال لتراها."),
                              button: tr("Open Discover", "افتح «اكتشف»")) { way.tab = .discover }
                } else {
                    Text(Lang.isArabic ? "من \(counted(p.rated, "", "", "عمل واحد قيّمته", "عملين قيّمتهما", "أعمال قيّمتها", "عملًا قيّمته"))، ومتوسطك \(String(format: "%.1f", p.mean)) من 5"
                                       : "From \(counted(p.rated, "title", "titles", "", "", "", "")) you rated, \(String(format: "%.1f", p.mean)) of 5 on average").font(.subheadline).foregroundStyle(Look.dim)
                    if !p.genre.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("Genres", "التصنيفات")).font(.headline).padding(.bottom, 6)
                            ForEach(p.genre.keys.sorted { (p.genre[$0] ?? 0, $1) > (p.genre[$1] ?? 0, $0) }, id: \.self) { g in AffinityBar(label: genreLabel(g), value: p.genre[g] ?? 0) }
                        }
                        .card()
                    }
                    if !p.lens.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("What matters to you", "ما يهمّك")).font(.headline).padding(.bottom, 6)
                            ForEach(Lens.allCases.filter { p.lens[$0] != nil }.sorted { (p.lens[$0] ?? 0) > (p.lens[$1] ?? 0) }) { l in AffinityBar(label: l.label, value: p.lens[l] ?? 0) }
                        }
                        .card()
                    }
                    Text(tr("Average stars you gave. Past the middle line is what you like.", "متوسط النجوم التي أعطيتها. وما تجاوز خط المنتصف هو ما تحبه.")).font(.footnote).foregroundStyle(Look.dim)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Look.page)
        .navigationTitle(tr("My taste", "ذائقتي"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var journal: Journal
    @State private var s = Settings()
    @State private var loaded = false
    @State private var status: String?

    var body: some View {
        Form {
            Section {
                TextField(tr("TMDb API key", "مفتاح TMDb"), text: $s.tmdbKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            } header: {
                Text("TMDb")
            } footer: {
                Text(tr("A free API key from themoviedb.org (Settings › API) adds search, posters and what's new. It stays on this phone.",
                        "مفتاح مجاني من themoviedb.org (الإعدادات › API) يضيف البحث والملصقات والجديد، ويبقى على هذا الجوال."))
            }
            Section(tr("My library (Jellyfin, optional)", "مكتبتي (Jellyfin، اختياري)")) {
                TextField(tr("Server address (http://…:8096)", "عنوان الخادم (http://…:8096)"), text: $s.jellyfinUrl)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                TextField(tr("Jellyfin API key", "مفتاح Jellyfin"), text: $s.jellyfinKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            Section {
                Button(tr("Save", "حفظ")) {
                    journal.setSettings(trimmed)
                    status = tr("Saved", "حُفظ")
                }
                if !s.jellyfinUrl.isEmpty && !s.jellyfinKey.isEmpty {
                    Button(tr("Sync library", "زامن المكتبة")) { Task { await syncLibrary() } }
                }
                if let status { Text(status).font(.footnote) }
            }
        }
        .flat()
        .navigationTitle(tr("TMDb and my library", "TMDb ومكتبتي"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if !loaded { s = journal.settings; loaded = true } }
    }

    private var trimmed: Settings {
        var t = s
        t.tmdbKey = t.tmdbKey.trimmingCharacters(in: .whitespaces)
        t.jellyfinUrl = t.jellyfinUrl.trimmingCharacters(in: .whitespaces)
        t.jellyfinKey = t.jellyfinKey.trimmingCharacters(in: .whitespaces)
        return t
    }

    private func syncLibrary() async {
        let t = trimmed
        journal.setSettings(t)
        do {
            let ids = try await Catalog.jellyfinTmdbIds(server: t.jellyfinUrl, key: t.jellyfinKey)
            for title in journal.titles {
                let inLib = title.tmdbId.map { ids.contains($0) } ?? false
                if inLib != title.inLibrary { var c = title; c.inLibrary = inLib; journal.upsert(c) }
            }
            status = Lang.isArabic ? "مكتبتك فيها \(ids.count) عملًا" : "Your library has \(ids.count) titles"
        } catch {
            status = error.localizedDescription
        }
    }
}

/// The export file, shared through the system sheet.
struct ExportFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName("cinema-taste-\(Day.today).json")
    }
}

struct AboutView: View {
    @EnvironmentObject private var journal: Journal
    @State private var importing = false
    @State private var confirm = false
    @State private var status: String?

    var body: some View {
        List {
            Section {
                Text(tr("""
                Cinema Taste is your film and series journal. Rate what you watch and what mattered in it, keep what you want to watch, and see which titles fit your taste and why.

                Your journal stays on this phone. Nothing is uploaded, and there is no AI model in this app.
                """, """
                الذائقة السينمائية دفترك للأفلام والمسلسلات: قيّم ما تشاهده وما أثّر فيك منه، واحفظ ما تريد مشاهدته، واعرف ما يناسب ذائقتك ولماذا.

                دفترك يبقى على هذا الجوال، ولا يُرفع منه شيء، ولا نموذج ذكاء اصطناعي في هذا التطبيق.
                """))
            }
            Section {
                ShareLink(item: ExportFile(data: journal.exportJSON()), preview: SharePreview("cinema-taste-\(Day.today).json")) {
                    Label(tr("Export journal", "تصدير الدفتر"), systemImage: "square.and.arrow.up")
                }
                Button { importing = true } label: { Label(tr("Import journal", "استيراد الدفتر"), systemImage: "square.and.arrow.down") }
                Button(tr("Delete all titles", "حذف كل الأعمال"), role: .destructive) { confirm = true }
                if let status { Text(status).font(.footnote) }
            } footer: {
                Text(tr("The exported file holds your titles only, without your keys.", "الملف المصدَّر فيه أعمالك فقط، بلا مفاتيحك."))
            }
            Section {
                Link(tr("Source code on GitHub", "الكود المصدري على GitHub"), destination: URL(string: "https://github.com/ibnkabed/cinema-taste-app")!)
                Text("Cinema Taste \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") · Copyright (c) 2026 IbnKabed").font(.caption).foregroundStyle(.secondary)
                    .environment(\.layoutDirection, .leftToRight)
                Text(tr("Film data from TMDb when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.",
                        "بيانات الأفلام من TMDb عند إضافة مفتاحك. يستخدم هذا التطبيق واجهة TMDb دون أن تعتمده TMDb أو تصادق عليه."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .flat()
        .navigationTitle(tr("About and data", "عن التطبيق والبيانات"))
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                try journal.importJSON(Data(contentsOf: url))
                status = tr("Imported", "استُورد الدفتر")
            } catch {
                status = error.localizedDescription
            }
        }
        .confirmationDialog(tr("Delete every title from this phone?", "حذف كل الأعمال من هذا الجوال؟"),
                            isPresented: $confirm, titleVisibility: .visible) {
            Button(tr("Delete", "حذف"), role: .destructive) { journal.clear() }
        }
    }
}
