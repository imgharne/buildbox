import SwiftUI

/// Identity: "the pastry box". Blush icing pink, cocoa ink, raspberry accent, piped-dot borders and a soft serif headline.
enum Theme {
    static let bg        = Color(red: 1.0, green: 0.945, blue: 0.933)
    static let card      = Color.white
    static let ink       = Color(red: 0.231, green: 0.141, blue: 0.125)
    static let dim       = Color(red: 0.231, green: 0.141, blue: 0.125).opacity(0.55)
    static let primary   = Color(red: 0.231, green: 0.141, blue: 0.125)
    static let onPrimary = Color(red: 1.0, green: 0.945, blue: 0.933)
    static let accent    = Color(red: 0.839, green: 0.200, blue: 0.424)
    static let line      = Color(red: 0.231, green: 0.141, blue: 0.125).opacity(0.08)
    static let radius: CGFloat = 22
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .serif) }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .rounded).monospacedDigit() }
}

struct Panel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card).shadow(color: Color(red: 0.84, green: 0.2, blue: 0.42).opacity(0.08), radius: 10, y: 4))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).inset(by: 5).stroke(Theme.accent.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [1, 5])))
    }
}
extension View {
    func panel() -> some View { modifier(Panel()) }
    func themedCard() -> some View { padding(16).modifier(Panel()) }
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
                Text(title).font(.system(size: 17, weight: .bold, design: .serif))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct AppMark: View {
    var size: CGFloat = 150
    var body: some View {
        ZStack {
            Circle().fill(Theme.accent.opacity(0.12)).frame(width: size)
            Image(systemName: "birthday.cake.fill").font(.system(size: size * 0.42)).foregroundStyle(Theme.accent)
            Text(verbatim: "$").font(.system(size: size * 0.2, weight: .heavy, design: .serif)).foregroundStyle(.white)
                .frame(width: size * 0.3, height: size * 0.3).background(Circle().fill(Theme.ink)).offset(x: size * 0.3, y: -size * 0.28)
        }.frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
