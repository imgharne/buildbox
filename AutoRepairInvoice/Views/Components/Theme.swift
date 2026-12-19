import SwiftUI

/// Identity: "rolling tool chest". Charcoal steel drawers, toolbox red, amber status tags, brushed-chrome hairlines,
/// condensed italic headings like a shop sign and monospaced numbers like a parts counter.
enum Theme {
    static let bg        = Color(red: 0.090, green: 0.098, blue: 0.110)   // #17191C
    static let card      = Color(red: 0.137, green: 0.153, blue: 0.173)   // #23272C drawer
    static let drawer    = Color(red: 0.180, green: 0.196, blue: 0.220)
    static let ink       = Color(red: 0.95, green: 0.95, blue: 0.94)
    static let dim       = Color(red: 0.62, green: 0.64, blue: 0.66)
    static let primary   = Color(red: 0.878, green: 0.196, blue: 0.176)   // toolbox red #E0322D
    static let onPrimary = Color.white
    static let amber     = Color(red: 0.961, green: 0.651, blue: 0.137)   // #F5A623
    static let green     = Color(red: 0.30, green: 0.75, blue: 0.45)
    static let chrome    = Color.white.opacity(0.10)
    static let radius: CGFloat = 8
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.condensed).italic() }
    static func mono(_ size: CGFloat, _ w: Font.Weight = .semibold) -> Font { .system(size: size, weight: w, design: .monospaced) }
}

/// A tool-chest drawer: steel panel, chrome hairline and a recessed handle line at the top.
struct DrawerCard: ViewModifier {
    var handle = true
    func body(content: Content) -> some View {
        content.padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card)
                    .overlay(alignment: .top) {
                        if handle { Capsule().fill(Color.black.opacity(0.45)).frame(width: 44, height: 4).padding(.top, 5) }
                    }
            )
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
                Text(title).font(.system(size: 18, weight: .heavy).width(.condensed).italic()).textCase(.uppercase)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Status tag like a coloured repair-order tag hanging on a key.
struct StatusTag: View {
    let status: JobStatus
    var body: some View {
        Text(status.title).font(.system(size: 11, weight: .heavy).width(.condensed)).textCase(.uppercase)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .foregroundStyle(status == .estimate || status == .inProgress ? Color.black : .white)
            .background(status.color).clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

/// Wrench + invoice mark used on the paywall and onboarding.
struct ShopMark: View {
    var size: CGFloat = 150
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.08).fill(Color.white).frame(width: size * 0.62, height: size * 0.8)
                .overlay(alignment: .top) {
                    VStack(alignment: .leading, spacing: size * 0.045) {
                        RoundedRectangle(cornerRadius: 2).fill(Theme.primary).frame(width: size * 0.3, height: size * 0.05)
                        ForEach(0..<4, id: \.self) { i in
                            HStack {
                                RoundedRectangle(cornerRadius: 1).fill(Color.black.opacity(0.25)).frame(width: size * (i == 3 ? 0.16 : 0.26), height: size * 0.025)
                                Spacer()
                                RoundedRectangle(cornerRadius: 1).fill(Color.black.opacity(i == 3 ? 0.8 : 0.35)).frame(width: size * 0.1, height: size * 0.025)
                            }
                        }
                    }
                    .padding(size * 0.06)
                }
                .rotationEffect(.degrees(-6))
            Image(systemName: "wrench.adjustable.fill").font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(Theme.primary).rotationEffect(.degrees(35)).offset(x: size * 0.25, y: size * 0.22)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
        }
        .frame(width: size, height: size)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
