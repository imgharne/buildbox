import SwiftUI

/// Identity: "punch-card time clock" — manila card stock, black ink, signal orange, condensed numerals,
/// perforated edges and stamped labels. Light only.
enum Theme {
    static let bg        = Color(red: 0.953, green: 0.910, blue: 0.812)   // manila #F3E8CF
    static let card      = Color(red: 0.992, green: 0.976, blue: 0.937)   // card stock
    static let ink       = Color(red: 0.086, green: 0.086, blue: 0.094)   // #161618
    static let primary   = Color(red: 1.000, green: 0.353, blue: 0.122)   // signal orange #FF5A1F
    static let onPrimary = Color.white
    static let accent2   = Color(red: 0.157, green: 0.396, blue: 0.957)   // ballpoint blue
    static let radius: CGFloat = 6
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).width(.condensed) }
    static func digits(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .monospaced) }
    static let projectColors: [Color] = [primary, accent2, Color(red: 0.13, green: 0.55, blue: 0.33), Color(red: 0.62, green: 0.25, blue: 0.70),
                                         Color(red: 0.85, green: 0.65, blue: 0.10), Color(red: 0.80, green: 0.20, blue: 0.30), Color(red: 0.20, green: 0.60, blue: 0.70), ink]
}

/// Card stock with a thin ink rule and a perforated top edge.
struct PunchCard: ViewModifier {
    var perforated = true
    func body(content: Content) -> some View {
        content.padding(16)
            .background(Theme.card)
            .overlay(alignment: .top) {
                if perforated {
                    HStack(spacing: 7) { ForEach(0..<40, id: \.self) { _ in Circle().fill(Theme.bg).frame(width: 5, height: 5) } }
                        .frame(maxWidth: .infinity).clipped().offset(y: -2.5)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.ink.opacity(0.85), lineWidth: 1.2))
    }
}
extension View {
    func themedCard() -> some View { modifier(PunchCard(perforated: false)) }
    func punchCard() -> some View { modifier(PunchCard()) }
}

/// Stamped label, like a time-clock column header.
struct Stamp: View {
    let text: LocalizedStringKey
    var color: Color = Theme.ink
    var body: some View {
        Text(text).font(.system(size: 11, weight: .heavy, design: .monospaced)).tracking(1.5).textCase(.uppercase)
            .foregroundStyle(color)
    }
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
                Text(title).font(.system(size: 18, weight: .heavy).width(.condensed)).textCase(.uppercase).tracking(1)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
            .background(RoundedRectangle(cornerRadius: Theme.radius).fill(Theme.ink).offset(x: 0, y: 4))
        }
        .buttonStyle(.plain)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }

func hms(_ t: TimeInterval) -> String {
    let s = max(0, Int(t)); return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
}
func hm(_ t: TimeInterval) -> String {
    let m = max(0, Int(t / 60)); return String(format: "%d:%02d", m / 60, m % 60)
}
func hoursDecimal(_ t: TimeInterval) -> String { String(format: "%.2f", t / 3600) }
