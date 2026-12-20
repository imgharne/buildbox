import SwiftUI

/// Identity: "scrubs & chart" — clinical mint-white, deep scrubs teal, coral alerts, an ECG trace motif,
/// wide (expanded) headings and chart-style hairline grids.
enum Theme {
    static let bg        = Color(red: 0.937, green: 0.969, blue: 0.957)   // #EFF7F4
    static let card      = Color.white
    static let ink       = Color(red: 0.055, green: 0.180, blue: 0.180)   // #0E2E2E
    static let primary   = Color(red: 0.039, green: 0.420, blue: 0.408)   // scrubs teal #0A6B68
    static let onPrimary = Color.white
    static let coral     = Color(red: 1.0, green: 0.42, blue: 0.357)      // #FF6B5B
    static let good      = Color(red: 0.15, green: 0.62, blue: 0.40)
    static let radius: CGFloat = 18
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold).width(.expanded) }
}

/// A thin ECG trace used as a divider / decoration.
struct ECGLine: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); let m = r.midY; let w = r.width
        p.move(to: CGPoint(x: 0, y: m))
        let beats = max(1, Int(w / 120))
        for b in 0..<beats {
            let x = CGFloat(b) * w / CGFloat(beats); let u = w / CGFloat(beats)
            p.addLine(to: CGPoint(x: x + u * 0.35, y: m))
            p.addLine(to: CGPoint(x: x + u * 0.42, y: m - r.height * 0.18))
            p.addLine(to: CGPoint(x: x + u * 0.48, y: m + r.height * 0.12))
            p.addLine(to: CGPoint(x: x + u * 0.53, y: r.minY))
            p.addLine(to: CGPoint(x: x + u * 0.59, y: r.maxY))
            p.addLine(to: CGPoint(x: x + u * 0.65, y: m))
            p.addLine(to: CGPoint(x: x + u * 0.78, y: m - r.height * 0.1))
            p.addLine(to: CGPoint(x: x + u * 0.86, y: m))
            p.addLine(to: CGPoint(x: x + u, y: m))
        }
        return p
    }
}

struct ChartCard: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(16).background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.primary.opacity(0.12), lineWidth: 1))
    }
}
extension View { func themedCard() -> some View { modifier(ChartCard()) } }

struct ThemedButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    var color: Color = Theme.primary
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.system(size: 17, weight: .bold).width(.expanded))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.onPrimary).background(color).clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
