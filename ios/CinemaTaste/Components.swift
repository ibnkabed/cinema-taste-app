import SwiftUI

struct Stars: View {
    let value: Int
    var size: CGFloat = 18
    var onChange: ((Int) -> Void)?

    var body: some View {
        if let onChange {
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { i in
                    Image(systemName: i <= value ? "star.fill" : "star")
                        .font(.system(size: size)).foregroundStyle(Look.star)
                        .frame(minWidth: 36, minHeight: 44).contentShape(Rectangle())
                        .onTapGesture { onChange(i) }
                        .accessibilityIdentifier("star-\(i)")
                        .accessibilityLabel(Lang.isArabic ? "\(i) من 5" : "\(i) of 5")
                        .accessibilityAddTraits(.isButton)
                }
            }
        } else {
            HStack(spacing: 2) {
                ForEach(1...5, id: \.self) { i in
                    Image(systemName: i <= value ? "star.fill" : "star").font(.system(size: size)).foregroundStyle(Look.star)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Lang.isArabic ? "\(value) من 5" : "\(value) of 5")
        }
    }
}

/// The fit as a big number, the way a review prints its score.
struct FitNumber: View {
    let score: Int?
    var size: CGFloat = 25

    var body: some View {
        VStack(spacing: 0) {
            Text(score.map { String($0) } ?? "–").font(.system(size: size, weight: .heavy, design: .rounded)).monospacedDigit()
                .foregroundStyle(score.map { $0 >= 70 ? Look.good : $0 >= 45 ? Look.goldText : Look.bad } ?? Look.dim)
            Text(tr("fit", "يناسبك")).font(.system(size: 11)).foregroundStyle(Look.dim)
        }
        .frame(minWidth: 44)
        .accessibilityElement(children: .combine)
    }
}

/// The poster from TMDb, or a tile in the colour and sign of the title's first genre.
struct Poster: View {
    let title: Title
    let width: CGFloat
    var height: CGFloat { width * 1.5 }

    var body: some View {
        let sign = genreSign(title.genres.first)
        ZStack {
            LinearGradient(colors: [Look.pair(sign.color, sign.color), Look.pair(sign.color, sign.color).opacity(0.72)], startPoint: .top, endPoint: .bottom)
                .background(.black)
            VStack(spacing: width * 0.08) {
                Image(systemName: title.genres.isEmpty && title.series ? "tv.fill" : sign.symbol).font(.system(size: width * 0.3))
                if width >= 90 {
                    Text(title.name).font(.system(size: width * 0.115, weight: .bold)).multilineTextAlignment(.center).lineLimit(3).padding(.horizontal, 6)
                }
            }
            .foregroundStyle(.white.opacity(0.92))
            if let url = URL(string: title.poster), !title.poster.isEmpty {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { Color.clear }
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityHidden(true)
    }
}

/// One title in a list: poster, what it is, one line about it, and how well it fits.
struct TitleRow: View {
    let title: Title
    var score: Int?
    var showsScore = true

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Poster(title: title, width: 66)
            VStack(alignment: .leading, spacing: 4) {
                Text(title.name).font(.body.weight(.bold)).lineLimit(2)
                Text(metaLine(title)).font(.footnote).foregroundStyle(Look.dim).lineLimit(2)
                if title.watched && title.rating > 0 { Stars(value: title.rating, size: 13) }
                let line = title.watched && !title.note.isEmpty ? title.note : title.synopsis
                if !line.isEmpty { Text(line).font(.footnote).lineLimit(2).foregroundStyle(Look.ink.opacity(0.8)) }
                if title.inLibrary || title.newSeason {
                    HStack(spacing: 6) {
                        if title.newSeason { Pill(text: tr("New season", "موسم جديد"), color: Look.good) }
                        if title.inLibrary { Pill(text: tr("In your library", "في مكتبتك"), color: Look.goldText) }
                    }
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if showsScore { FitNumber(score: score) }
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Look.line).frame(height: 1) }
        .contentShape(Rectangle())
    }
}

func metaLine(_ t: Title) -> String {
    var parts = [t.series ? tr("Series", "مسلسل") : tr("Film", "فيلم")]
    if let y = t.year { parts.append(String(y)) }
    if !t.genres.isEmpty { parts.append(genreList(t.genres)) }
    if let s = t.score { parts.append("TMDb " + String(format: "%.1f", s)) }
    return parts.joined(separator: " · ")
}

/// A row that opens its title.
struct TitleLink: View {
    @EnvironmentObject private var journal: Journal
    let title: Title
    let profile: TasteProfile
    var showsScore = true

    var body: some View {
        NavigationLink { TitleDetailView(start: title) } label: { TitleRow(title: title, score: journal.shownScore(title, profile), showsScore: showsScore) }
            .buttonStyle(.plain)
    }
}

/// How the user rates a genre or a lens, as a bar from its middle: past it is liked, before it is not.
struct AffinityBar: View {
    let label: String
    /// -1..1
    let value: Double

    var body: some View {
        HStack(spacing: 10) {
            Text(label).font(.subheadline).frame(width: 104, alignment: .leading)
            HStack(spacing: 0) {
                half(value < 0, Look.bad, .trailing)
                Rectangle().fill(Look.dim).frame(width: 1.5)
                half(value >= 0, Look.good, .leading)
            }
            .frame(height: 10).background(Look.inner, in: Capsule())
            Text(String(format: "%.1f", 3 + 2 * value)).font(.subheadline.weight(.bold)).monospacedDigit().frame(width: 34, alignment: .trailing)
        }
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }

    private func half(_ filled: Bool, _ color: Color, _ side: Alignment) -> some View {
        GeometryReader { g in
            Capsule().fill(filled ? color : .clear).frame(width: max(g.size.width * abs(value), 3)).frame(maxWidth: .infinity, alignment: side)
        }
    }
}
