import SwiftUI
import UniformTypeIdentifiers

struct MoreView: View {
    var body: some View {
        List {
            NavigationLink { TasteView() } label: { Label(tr("My taste", "ذائقتي"), systemImage: "chart.bar.fill") }
            NavigationLink { SettingsView() } label: {
                Label(tr("Settings: TMDb and Jellyfin library", "الإعدادات: TMDb ومكتبة Jellyfin"), systemImage: "gearshape.fill")
            }
            NavigationLink { AboutView() } label: { Label(tr("About and data", "عن التطبيق والبيانات"), systemImage: "info.circle.fill") }
        }
        .navigationTitle(tr("More", "المزيد"))
    }
}

struct TasteView: View {
    @EnvironmentObject private var journal: Journal

    var body: some View {
        let p = journal.profile()
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if p.genre.isEmpty && p.lens.isEmpty {
                    Text(tr("Rate a few titles to see your taste.", "قيّم بضعة أعمال لترى ذائقتك.")).foregroundStyle(.secondary)
                } else {
                    Text(tr("Genres you rate highest", "التصنيفات الأعلى عندك")).font(.headline)
                    ForEach(p.genre.keys.sorted { (p.genre[$0] ?? 0) > (p.genre[$1] ?? 0) }, id: \.self) { g in
                        AffinityBar(label: g, value: p.genre[g] ?? 0)
                    }
                    if !p.lens.isEmpty {
                        Text(tr("What matters to you", "ما يهمّك")).font(.headline)
                        ForEach(Lens.allCases.filter { p.lens[$0] != nil }.sorted { (p.lens[$0] ?? 0) > (p.lens[$1] ?? 0) }) { l in
                            AffinityBar(label: l.label, value: p.lens[l] ?? 0)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(tr("My taste", "ذائقتي"))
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
                TextField("TMDb API key", text: $s.tmdbKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            } header: {
                Text("TMDb")
            } footer: {
                Text(tr("A free API key from themoviedb.org (Settings › API) adds search, posters and what's new. It stays on this phone.",
                        "مفتاح مجاني من themoviedb.org (الإعدادات › API) يضيف البحث والملصقات والجديد، ويبقى على هذا الجوال."))
            }
            Section(tr("My library (Jellyfin, optional)", "مكتبتي (Jellyfin، اختياري)")) {
                TextField(tr("Server address (http://…:8096)", "عنوان الخادم (http://…:8096)"), text: $s.jellyfinUrl)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                TextField("Jellyfin API key", text: $s.jellyfinKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            Section {
                Button(tr("Save", "حفظ")) {
                    journal.setSettings(trimmed)
                    status = tr("Saved", "حُفظ")
                }
                if !s.jellyfinUrl.isEmpty && !s.jellyfinKey.isEmpty {
                    Button(tr("Sync library 💾", "زامن المكتبة 💾")) { Task { await syncLibrary() } }
                }
                if let status { Text(status).font(.footnote) }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .navigationTitle(tr("Settings", "الإعدادات"))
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
                Cinema Taste is your film and series journal. Rate what you watch and what mattered in it, keep a watchlist, and see which titles fit your taste.

                Your journal stays on this phone. Nothing is uploaded, and there is no AI model in this app.
                """, """
                الذائقة السينمائية دفترك للأفلام والمسلسلات: قيّم ما تشاهده وما أثّر فيك منه، واحتفظ بقائمة مشاهدة، واعرف ما يناسب ذائقتك.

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
            }
            Section {
                Link(tr("Source code on GitHub", "الكود المصدري على GitHub"), destination: URL(string: "https://github.com/ibnkabed/cinema-taste-app")!)
                Text("Copyright (c) 2026 IbnKabed").font(.caption).foregroundStyle(.secondary)
                    .environment(\.layoutDirection, .leftToRight)
                Text(tr("Film data from TMDb when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.",
                        "بيانات الأفلام من TMDb عند إضافة مفتاحك. يستخدم هذا التطبيق واجهة TMDb دون أن تعتمده TMDb أو تصادق عليه."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(tr("About and data", "عن التطبيق والبيانات"))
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
