import SwiftUI

/// Pastel, K-beauty inspired palette used across the app.
enum Theme {
    static let blush      = Color(red: 0.98, green: 0.80, blue: 0.84)
    static let rose       = Color(red: 0.93, green: 0.47, blue: 0.60)
    static let deepRose   = Color(red: 0.78, green: 0.30, blue: 0.45)
    static let lavender   = Color(red: 0.80, green: 0.76, blue: 0.96)
    static let mint       = Color(red: 0.76, green: 0.93, blue: 0.86)
    static let peach      = Color(red: 1.00, green: 0.86, blue: 0.76)
    static let cream      = Color(red: 1.00, green: 0.97, blue: 0.96)
    static let ink        = Color(red: 0.25, green: 0.18, blue: 0.24)

    static let background = LinearGradient(
        colors: [cream, Color(red: 0.99, green: 0.92, blue: 0.94)],
        startPoint: .top, endPoint: .bottom)

    static let accentGradient = LinearGradient(
        colors: [rose, Color(red: 0.72, green: 0.55, blue: 0.93)],
        startPoint: .leading, endPoint: .trailing)
}

struct CardStyle: ViewModifier {
    var color: Color = .white
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(color.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Theme.rose.opacity(0.12), radius: 12, y: 6)
    }
}

extension View {
    func card(_ color: Color = .white) -> some View { modifier(CardStyle(color: color)) }
}

struct PrimaryButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(.white)
            .background(Theme.accentGradient)
            .clipShape(Capsule())
            .shadow(color: Theme.rose.opacity(0.35), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
    }
}

struct TagChip: View {
    let text: String
    var selected = false
    var body: some View {
        Text(text)
            .font(.footnote.weight(.medium))
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(selected ? Theme.rose : Color.white)
            .foregroundStyle(selected ? .white : Theme.ink)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.rose.opacity(0.3), lineWidth: selected ? 0 : 1))
    }
}

struct PremiumBadge: View {
    var body: some View {
        Label("PRO", systemImage: "crown.fill")
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Theme.accentGradient)
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }
}

/// Localize a runtime string (catalog data) through Localizable.strings.
func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
