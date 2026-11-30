import SwiftUI

struct Stars: View {
    let value: Int
    var size: CGFloat = 18
    var onChange: ((Int) -> Void)?

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= value ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(gold)
                    .onTapGesture { onChange?(i) }
                    .accessibilityIdentifier("star-\(i)")
                    .accessibilityAddTraits(.isButton)
            }
        }
    }
}

struct ScoreBadge: View {
    let score: Int
    var size: CGFloat = 46

    var body: some View {
        let c = score >= 70 ? fitGreen : score >= 45 ? gold : alertRed
        Text("\(score)")
            .font(.system(size: size / 3, weight: .bold))
            .foregroundStyle(c)
            .frame(width: size, height: size)
            .background(c.opacity(0.16), in: Circle())
    }
}

struct Poster: View {
    let title: Title
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(Color(.tertiarySystemFill))
            if let url = URL(string: title.poster), !title.poster.isEmpty {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    ProgressView()
                }
            } else {
                Image(systemName: title.series ? "tv" : "film").foregroundStyle(.secondary)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct TitleRow: View {
    let title: Title
    let score: Int?

    var body: some View {
        HStack(spacing: 12) {
            Poster(title: title, width: 54, height: 80)
            VStack(alignment: .leading, spacing: 4) {
                Text(title.name + (title.year.map { " (\($0))" } ?? "")).font(.headline).lineLimit(2)
                Text((title.series ? tr("Series", "مسلسل") : tr("Film", "فيلم"))
                     + (title.genres.isEmpty ? "" : " · " + title.genres.prefix(3).joined(separator: ", ")))
                    .font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    if title.watched { Stars(value: title.rating, size: 12) }
                    if let s = title.score { Text("TMDb " + String(format: "%.1f", s)).font(.caption2).foregroundStyle(.secondary) }
                    if title.inLibrary { Text("💾").font(.caption) }
                    if title.newSeason { Text(tr("New season", "موسم جديد")).font(.caption2.weight(.semibold)).foregroundStyle(fitGreen) }
                }
            }
            Spacer(minLength: 0)
            if let score { ScoreBadge(score: score) }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct SectionHeader: View {
    let title: String
    var action: String?
    var onAction: () -> Void = {}

    var body: some View {
        HStack {
            Text(title).font(.title3.bold())
            Spacer()
            if let action { Button(action, action: onAction).font(.subheadline) }
        }
        .padding(.top, 6)
    }
}

struct AffinityBar: View {
    let label: String
    /// -1..1
    let value: Double

    var body: some View {
        HStack {
            Text(label).font(.footnote).frame(width: 110, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5).fill(Color(.tertiarySystemFill))
                    RoundedRectangle(cornerRadius: 5)
                        .fill(value >= 0 ? violet : alertRed)
                        .frame(width: g.size.width * CGFloat(min(max((value + 1) / 2, 0.03), 1)))
                }
            }
            .frame(height: 10)
        }
        .padding(.vertical, 3)
    }
}

/// A shelf picker shown as chips.
struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? violet : Color(.tertiarySystemFill), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
