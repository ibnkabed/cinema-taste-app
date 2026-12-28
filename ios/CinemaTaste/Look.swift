import SwiftUI
import UIKit

/// Cinema Taste's own colours: a dark hall with gold light, and a warm paper look for the day.
enum Look {
    static func pair(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { traits in
            let v = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }

    static let page = pair(0xF7F4EC, 0x04060D)
    static let card = pair(0xFFFFFF, 0x0B1223)
    static let inner = pair(0xEFE9DB, 0x16223D)
    static let line = pair(0xE2DBCA, 0x1D2942)
    static let ink = pair(0x1B1A17, 0xEEF4FD)
    static let dim = pair(0x676154, 0x93A2BD)
    /// Gold as a surface, with dark text on it, and gold as text.
    static let gold = Color(red: 0xE0 / 255, green: 0xAB / 255, blue: 0x4F / 255)
    static let onGold = Color(red: 0x1A / 255, green: 0x12 / 255, blue: 0x04 / 255)
    static let goldText = pair(0x855500, 0xF7D28D)
    static let star = pair(0xC98A16, 0xE0AB4F)
    static let good = pair(0x237A53, 0x5FC39A)
    static let bad = pair(0xB83F48, 0xE5777F)
}

extension View {
    func card(_ padding: CGFloat = 14) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Look.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Look.line))
    }

    /// A list or a form on the app's page colour.
    func flat() -> some View { scrollContentBackground(.hidden).background(Look.page) }
}

struct Pill: View {
    let text: String
    var color = Look.dim

    var body: some View {
        Text(text).font(.caption.weight(.semibold)).lineLimit(1).fixedSize()
            .foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
    }
}

/// Two to four choices side by side.
struct Segments<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var chosen: T

    var body: some View {
        HStack(spacing: 3) {
            ForEach(items, id: \.0) { value, title in
                Button { chosen = value } label: {
                    Text(title).font(.subheadline.weight(chosen == value ? .bold : .regular)).lineLimit(1).minimumScaleFactor(0.75)
                        .foregroundStyle(chosen == value ? Look.onGold : Look.dim)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(chosen == value ? Look.gold : .clear, in: RoundedRectangle(cornerRadius: 11))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen == value ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Look.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Look.line))
    }
}

struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label).font(.subheadline.weight(selected ? .bold : .regular)).lineLimit(1).fixedSize()
                .padding(.horizontal, 14).frame(minHeight: 42)
                .foregroundStyle(selected ? Look.onGold : Look.ink)
                .background(selected ? Look.gold : Look.card, in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(selected ? .clear : Look.line))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct MainButton: ButtonStyle {
    var quiet = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
            .foregroundStyle(quiet ? Look.ink : Look.onGold)
            .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 48)
            .background(quiet ? Look.inner : Look.gold, in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// A page with nothing in it yet: what it is for, and the first step.
struct EmptyCard: View {
    let symbol: String
    let title: String
    let text: String
    var button = ""
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 24, weight: .semibold)).foregroundStyle(Look.goldText)
                .frame(width: 56, height: 56).background(Look.gold.opacity(0.16), in: Circle())
            Text(title).font(.title3.bold()).multilineTextAlignment(.center)
            Text(text).font(.subheadline).foregroundStyle(Look.dim).multilineTextAlignment(.center)
            if !button.isEmpty { Button(button, action: action).buttonStyle(MainButton()).padding(.top, 8) }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .card()
    }
}

struct Heading: View {
    let title: String
    var small = ""
    var action = ""
    var onAction: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.headline)
            if !small.isEmpty { Text(small).font(.footnote).foregroundStyle(Look.dim) }
            Spacer(minLength: 0)
            if !action.isEmpty { Button(action, action: onAction).font(.subheadline.weight(.semibold)).foregroundStyle(Look.goldText) }
        }
        .padding(.top, 10)
    }
}

/// Rows in one card, with a line between them.
struct Rows<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Look.card)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Look.line))
    }
}

struct RowLine: View {
    let symbol: String
    let title: String
    var text = ""
    var first = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(Look.goldText)
                .frame(width: 38, height: 38).background(Look.gold.opacity(0.16), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                if !text.isEmpty { Text(text).font(.footnote).foregroundStyle(Look.dim) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 6)
            Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(Look.dim)
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
        .overlay(alignment: .top) { if !first { Rectangle().fill(Look.line).frame(height: 1) } }
        .contentShape(Rectangle())
    }
}
