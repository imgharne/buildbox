import SwiftUI

/// Identity: "the lab printout". Pale clinic-mint paper, deep slate-green ink, monospaced figures
/// like a blood-test report, and one colour per mineral (K purple, Na blue, P orange).
enum Theme {
    static let bg        = Color(red: 0.937, green: 0.957, blue: 0.945)   // #EFF4F1
    static let card      = Color.white
    static let ink       = Color(red: 0.090, green: 0.188, blue: 0.169)   // #17302B
    static let dim       = Color(red: 0.090, green: 0.188, blue: 0.169).opacity(0.55)
    static let primary   = Color(red: 0.059, green: 0.431, blue: 0.353)   // #0F6E5A
    static let onPrimary = Color.white
    static let good      = Color(red: 0.18, green: 0.60, blue: 0.38)
    static let warn      = Color(red: 0.90, green: 0.62, blue: 0.10)
    static let bad       = Color(red: 0.82, green: 0.24, blue: 0.22)
    static let rule      = Color(red: 0.090, green: 0.188, blue: 0.169).opacity(0.10)
    static let radius: CGFloat = 12
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .monospaced) }
}

/// Report card: white sheet with a coloured rule on the left edge.
struct ReportCard: ViewModifier {
    var accent: Color = Theme.primary
    func body(content: Content) -> some View {
        content.padding(16)
            .background(Theme.card)
            .overlay(alignment: .leading) { Rectangle().fill(accent).frame(width: 4) }
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.rule, lineWidth: 1))
    }
}
extension View {
    func themedCard() -> some View { modifier(ReportCard()) }
    func report(_ accent: Color = Theme.primary) -> some View { modifier(ReportCard(accent: accent)) }
}

struct ThemedButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    var color: Color = Theme.primary
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Coloured chip with the element symbol, like a periodic-table tile.
struct ElementTile: View {
    let n: Nutrient
    var size: CGFloat = 34
    var body: some View {
        Text(verbatim: n.symbol).font(.system(size: size * 0.42, weight: .heavy, design: .rounded)).foregroundStyle(.white)
            .frame(width: size, height: size).background(n.color).clipShape(RoundedRectangle(cornerRadius: size * 0.22))
    }
}

/// Small level dot (low / medium / high).
struct LevelDot: View {
    let level: Level?
    var body: some View { Circle().fill(level?.color ?? Theme.rule).frame(width: 9, height: 9) }
}

/// Bean-shaped kidney mark made of the three mineral tiles.
struct KidneyMark: View {
    var size: CGFloat = 160
    var body: some View {
        ZStack {
            Image(systemName: "drop.fill").font(.system(size: size * 0.62)).foregroundStyle(Theme.primary.opacity(0.14)).rotationEffect(.degrees(200))
            HStack(spacing: size * 0.04) {
                ElementTile(n: .potassium, size: size * 0.28).offset(y: size * 0.06)
                ElementTile(n: .sodium, size: size * 0.28).offset(y: -size * 0.06)
                ElementTile(n: .phosphorus, size: size * 0.28).offset(y: size * 0.06)
            }
        }
        .frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
