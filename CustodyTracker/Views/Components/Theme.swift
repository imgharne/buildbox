import SwiftUI

/// Identity: "the fridge calendar". Warm paper, navy marker ink, one colour per home
/// (teal for you, coral for the co-parent), masking-tape strips on cards and a serif headline.
enum Theme {
    static let bg        = Color(red: 0.980, green: 0.965, blue: 0.933)   // #FAF6EE paper
    static let card      = Color.white
    static let ink       = Color(red: 0.118, green: 0.165, blue: 0.227)   // #1E2A3A navy marker
    static let dim       = Color(red: 0.118, green: 0.165, blue: 0.227).opacity(0.55)
    static let parentA   = Color(red: 0.165, green: 0.616, blue: 0.561)   // #2A9D8F teal
    static let parentB   = Color(red: 0.906, green: 0.435, blue: 0.318)   // #E76F51 coral
    static let primary   = Color(red: 0.118, green: 0.165, blue: 0.227)
    static let onPrimary = Color(red: 0.980, green: 0.965, blue: 0.933)
    static let mustard   = Color(red: 0.914, green: 0.690, blue: 0.188)
    static let tape      = Color(red: 0.957, green: 0.886, blue: 0.663).opacity(0.85)
    static let green     = Color(red: 0.30, green: 0.62, blue: 0.40)
    static let red       = Color(red: 0.80, green: 0.25, blue: 0.22)
    static let line      = Color(red: 0.118, green: 0.165, blue: 0.227).opacity(0.10)
    static let radius: CGFloat = 14
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .serif) }
    static func hand(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
}

/// Paper card with a strip of masking tape at the top.
struct PaperCard: ViewModifier {
    var tape = true
    var tilt: Double = 0
    func body(content: Content) -> some View {
        content.padding(16)
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(Theme.card)
                .shadow(color: Theme.ink.opacity(0.08), radius: 6, y: 3))
            .overlay(alignment: .top) {
                if tape { Rectangle().fill(Theme.tape).frame(width: 64, height: 16).rotationEffect(.degrees(-3 + tilt)).offset(y: -8) }
            }
    }
}
extension View {
    func themedCard() -> some View { modifier(PaperCard()) }
    func paper(tape: Bool = true, tilt: Double = 0) -> some View { modifier(PaperCard(tape: tape, tilt: tilt)) }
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
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Little round marker dot in the parent's colour.
struct ParentDot: View {
    let parent: Int
    var size: CGFloat = 10
    var body: some View { Circle().fill(parent == 0 ? Theme.parentA : Theme.parentB).frame(width: size, height: size) }
}

/// Two houses with a heart between them.
struct HomesMark: View {
    var size: CGFloat = 160
    var body: some View {
        HStack(alignment: .bottom, spacing: size * 0.04) {
            Image(systemName: "house.fill").font(.system(size: size * 0.36)).foregroundStyle(Theme.parentA)
            Image(systemName: "heart.fill").font(.system(size: size * 0.16)).foregroundStyle(Theme.mustard).padding(.bottom, size * 0.12)
            Image(systemName: "house.fill").font(.system(size: size * 0.36)).foregroundStyle(Theme.parentB)
        }
        .frame(width: size, height: size * 0.7)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card).shadow(color: Theme.ink.opacity(0.08), radius: 8, y: 4).padding(-14))
        .overlay(alignment: .top) { Rectangle().fill(Theme.tape).frame(width: 70, height: 18).rotationEffect(.degrees(-4)).offset(y: -24) }
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
