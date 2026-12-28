import SwiftUI

/// Identity: "the apothecary label". Kraft cream paper, deep olive ink, amber flame accent, stitched label borders and small-caps headings.
enum Theme {
    static let bg        = Color(red: 0.965, green: 0.937, blue: 0.894)
    static let card      = Color(red: 1.0, green: 0.988, blue: 0.965)
    static let ink       = Color(red: 0.184, green: 0.227, blue: 0.173)
    static let dim       = Color(red: 0.184, green: 0.227, blue: 0.173).opacity(0.55)
    static let primary   = Color(red: 0.184, green: 0.227, blue: 0.173)
    static let onPrimary = Color(red: 0.965, green: 0.937, blue: 0.894)
    static let accent    = Color(red: 0.784, green: 0.502, blue: 0.118)
    static let line      = Color(red: 0.184, green: 0.227, blue: 0.173).opacity(0.08)
    static let radius: CGFloat = 6
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .serif).smallCaps() }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .serif).monospacedDigit() }
}

struct Panel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.ink.opacity(0.18), lineWidth: 1)).overlay(RoundedRectangle(cornerRadius: 3).inset(by: 4).stroke(Theme.ink.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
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
                Text(title).font(.system(size: 17, weight: .semibold, design: .serif).smallCaps())
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
        }
        .buttonStyle(.plain)
    }
}

struct AppMark: View {
    var size: CGFloat = 150
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.08).fill(Theme.card).frame(width: size * 0.5, height: size * 0.6)
                .overlay(RoundedRectangle(cornerRadius: size * 0.08).stroke(Theme.ink.opacity(0.4), lineWidth: 2))
                .overlay(Rectangle().fill(Theme.accent.opacity(0.25)).frame(height: size * 0.16)).offset(y: size * 0.12)
            Capsule().fill(Theme.ink).frame(width: size * 0.02, height: size * 0.1).offset(y: -size * 0.22)
            Image(systemName: "flame.fill").font(.system(size: size * 0.2)).foregroundStyle(Theme.accent).offset(y: -size * 0.33)
        }.frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
