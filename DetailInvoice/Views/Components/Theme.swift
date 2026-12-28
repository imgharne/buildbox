import SwiftUI

/// Identity: "showroom gloss". Pearl paint background, jet-black type, electric-teal ceramic accent
/// with a glossy highlight sweep across cards, and bold sporty italic headlines.
enum Theme {
    static let bg        = Color(red: 0.957, green: 0.957, blue: 0.949)   // #F4F4F2 pearl
    static let card      = Color.white
    static let drawer    = Color(red: 0.933, green: 0.937, blue: 0.937)
    static let ink       = Color(red: 0.067, green: 0.071, blue: 0.078)   // jet
    static let dim       = Color(red: 0.067, green: 0.071, blue: 0.078).opacity(0.5)
    static let primary   = Color(red: 0.000, green: 0.702, blue: 0.643)   // #00B3A4 ceramic teal
    static let onPrimary = Color.white
    static let amber     = Color(red: 1.000, green: 0.780, blue: 0.250)
    static let green     = Color(red: 0.200, green: 0.720, blue: 0.380)
    static let chrome    = Color.black.opacity(0.07)
    static let radius: CGFloat = 18
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).italic() }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w).monospacedDigit() }
}

/// White card with a soft diagonal gloss highlight, like light on fresh wax.
struct DrawerCard: ViewModifier {
    var handle = true
    func body(content: Content) -> some View {
        content.padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card)
                    .overlay(
                        LinearGradient(colors: [.clear, Color.white.opacity(handle ? 0.9 : 0), Theme.primary.opacity(handle ? 0.06 : 0), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
                    )
                    .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
            )
    }
}
extension View {
    func themedCard() -> some View { modifier(DrawerCard()) }
    func drawer(handle: Bool = true) -> some View { modifier(DrawerCard(handle: handle)) }
}

struct ThemedButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    var color: Color = Theme.ink
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.system(size: 17, weight: .heavy).italic())
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct StatusTag: View {
    let status: JobStatus
    var body: some View {
        Text(status.title).font(.system(size: 11, weight: .heavy).italic()).textCase(.uppercase)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .foregroundStyle(status == .estimate || status == .inProgress ? Theme.ink : .white)
            .background(status.color).clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

/// Car silhouette with a sparkle and a gloss sweep.
struct ShopMark: View {
    var size: CGFloat = 150
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Theme.primary, Color(red: 0.2, green: 0.45, blue: 0.95)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: size * 0.86)
            Image(systemName: "car.side.fill").font(.system(size: size * 0.36, weight: .bold)).foregroundStyle(.white).offset(y: size * 0.04)
            Image(systemName: "sparkle").font(.system(size: size * 0.18, weight: .bold)).foregroundStyle(.white).offset(x: size * 0.22, y: -size * 0.2)
            Capsule().fill(.white.opacity(0.35)).frame(width: size * 0.08, height: size * 0.7).rotationEffect(.degrees(35)).offset(x: -size * 0.12)
                .mask(Circle().frame(width: size * 0.86))
        }
        .frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
