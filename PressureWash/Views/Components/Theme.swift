import SwiftUI

/// Identity: "the clean stripe". Wet-concrete grey with one freshly washed bright stripe,
/// hose-blue accents, navy ink and wide rounded headlines like a truck door decal.
enum Theme {
    static let bg        = Color(red: 0.902, green: 0.918, blue: 0.933)   // #E6EAEE wet concrete
    static let card      = Color.white
    static let drawer    = Color(red: 0.937, green: 0.949, blue: 0.961)
    static let ink       = Color(red: 0.055, green: 0.133, blue: 0.200)   // #0E2233
    static let dim       = Color(red: 0.055, green: 0.133, blue: 0.200).opacity(0.55)
    static let primary   = Color(red: 0.039, green: 0.518, blue: 0.776)   // #0A84C6 hose blue
    static let onPrimary = Color.white
    static let amber     = Color(red: 0.996, green: 0.733, blue: 0.188)
    static let green     = Color(red: 0.180, green: 0.690, blue: 0.470)
    static let chrome    = Color(red: 0.055, green: 0.133, blue: 0.200).opacity(0.08)
    static let radius: CGFloat = 16
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded).width(.expanded) }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .rounded).monospacedDigit() }
}

/// White card with a blue "freshly washed" stripe along the top edge.
struct DrawerCard: ViewModifier {
    var handle = true
    func body(content: Content) -> some View {
        content.padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card))
            .overlay(alignment: .top) {
                if handle { Capsule().fill(LinearGradient(colors: [Theme.primary, Color(red: 0.45, green: 0.85, blue: 1)], startPoint: .leading, endPoint: .trailing)).frame(height: 4).padding(.horizontal, 18) }
            }
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.chrome, lineWidth: 1))
    }
}
extension View {
    func themedCard() -> some View { modifier(DrawerCard()) }
    func drawer(handle: Bool = true) -> some View { modifier(DrawerCard(handle: handle)) }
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
                Text(title).font(.system(size: 17, weight: .heavy, design: .rounded))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct StatusTag: View {
    let status: JobStatus
    var body: some View {
        Text(status.title).font(.system(size: 11, weight: .heavy, design: .rounded)).textCase(.uppercase)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .foregroundStyle(status == .estimate || status == .inProgress ? Theme.ink : .white)
            .background(status.color).clipShape(Capsule())
    }
}

/// Spray nozzle with a clean stripe cut through grime.
struct ShopMark: View {
    var size: CGFloat = 150
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.16).fill(Color(red: 0.55, green: 0.58, blue: 0.60)).frame(width: size * 0.9, height: size * 0.62)
            RoundedRectangle(cornerRadius: size * 0.16).fill(Color.white).frame(width: size * 0.9, height: size * 0.62)
                .mask(Rectangle().frame(width: size * 0.28).rotationEffect(.degrees(20)))
            Image(systemName: "drop.fill").font(.system(size: size * 0.3, weight: .bold)).foregroundStyle(Theme.primary).offset(y: -size * 0.02)
            HStack(spacing: size * 0.05) { ForEach(0..<3, id: \.self) { _ in Capsule().fill(Theme.primary.opacity(0.5)).frame(width: size * 0.03, height: size * 0.12) } }
                .offset(y: -size * 0.42)
        }
        .frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
