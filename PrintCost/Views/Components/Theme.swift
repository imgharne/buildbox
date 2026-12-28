import SwiftUI

/// Identity: "the build plate". Graphite printer chassis, textured PEI-gold plate cards, filament-orange accent and layer-line stripes.
enum Theme {
    static let bg        = Color(red: 0.086, green: 0.094, blue: 0.114)
    static let card      = Color(red: 0.137, green: 0.149, blue: 0.176)
    static let ink       = Color(red: 0.95, green: 0.95, blue: 0.96)
    static let dim       = Color(red: 0.95, green: 0.95, blue: 0.96).opacity(0.55)
    static let primary   = Color(red: 1.0, green: 0.478, blue: 0.122)
    static let onPrimary = Color.black
    static let accent    = Color(red: 1.0, green: 0.478, blue: 0.122)
    static let line      = Color(red: 0.95, green: 0.95, blue: 0.96).opacity(0.08)
    static let radius: CGFloat = 10
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .monospaced) }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .monospaced) }
}

struct Panel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card))
            .overlay(alignment: .leading) { VStack(spacing: 3) { ForEach(0..<6, id: \.self) { _ in Rectangle().fill(Theme.accent.opacity(0.5)).frame(width: 3, height: 2) } }.padding(.leading, 5) }.overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))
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
                Text(title).font(.system(size: 16, weight: .bold, design: .monospaced))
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
            RoundedRectangle(cornerRadius: size * 0.06).fill(Color(red: 0.78, green: 0.66, blue: 0.38)).frame(width: size * 0.8, height: size * 0.18).offset(y: size * 0.3)
            VStack(spacing: size * 0.012) { ForEach(0..<9, id: \.self) { i in Capsule().fill(Theme.accent.opacity(0.6 + Double(i) * 0.04)).frame(width: size * (0.2 + Double(i) * 0.04), height: size * 0.03) } }.offset(y: -size * 0.02)
            Rectangle().fill(Theme.ink.opacity(0.8)).frame(width: size * 0.06, height: size * 0.14).offset(y: -size * 0.32)
        }.frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
