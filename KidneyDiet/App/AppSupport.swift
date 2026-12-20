import SwiftUI

enum AppConfig {
    static let displayName = "Kidney Diet"
    static let revenueCatAPIKey = "appl_QuwzeUqaCXggDKaSNdicBGiRsZr"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Eat with your kidneys in mind."
    static let paywallSubtitle = "Track potassium, sodium, phosphorus, protein and fluid against the limits your care team gave you."
    static func paywallNote() -> String? { "Kidney Diet is a tracking tool, not medical advice. Always follow your nephrologist and renal dietitian." }
    static let premiumFeatures: [(String, String)] = [
        ("gauge.with.dots.needle.33percent", "Daily K, Na, P, protein and fluid totals"),
        ("magnifyingglass", "120+ foods with renal-friendly ratings"),
        ("drop.fill", "Fluid tracker for dialysis limits"),
        ("slider.horizontal.3", "Limits for CKD 3–5, hemo and PD, or your own"),
        ("chart.bar.fill", "7-day history to share with your dietitian"),
        ("star.fill", "Your own foods and favourites"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Know what's in your plate", text: "Every food shows its potassium, sodium and phosphorus with a simple low, medium or high rating."),
        .init(title: "Stay under your limits", text: "Log meals in seconds and watch your daily totals against your plan, fluid included."),
        .init(title: "Your plan, your numbers", text: "Start from a CKD or dialysis preset, then type the exact limits your renal dietitian gave you."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { KidneyStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { KidneyStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = KidneyStore.shared
    func body(content: Content) -> some View { content.environmentObject(store).preferredColorScheme(.light).tint(Theme.primary) }
}

struct MainTabView: View {
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()
    var body: some View {
        TabView(selection: $tab) {
            TodayView().tabItem { Label("Today", systemImage: "gauge.with.dots.needle.33percent") }.tag(0)
            FoodsView().tabItem { Label("Foods", systemImage: "magnifyingglass") }.tag(1)
            HistoryView().tabItem { Label("History", systemImage: "chart.bar.fill") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
    }
}

struct AppSettingsSections: View {
    var body: some View {
        Section {
            NavigationLink { LimitsView() } label: { Label("My daily limits", systemImage: "slider.horizontal.3") }
        } header: { Text("Plan") } footer: {
            Text("Kidney Diet is not a medical device and does not give medical advice. Food values are approximate. Always follow your nephrologist and renal dietitian.")
        }
    }
}

struct PaywallHero: View { var body: some View { KidneyMark(size: 170) } }

struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0:
            VStack(spacing: 10) {
                row("Banana, medium", .high); row("Apple, medium", .low); row("Potato, baked with skin", .high); row("White rice, cooked", .low)
            }.frame(width: 310).report()
        case 1:
            HStack(spacing: 14) {
                ForEach([Nutrient.potassium, .sodium, .phosphorus], id: \.self) { n in
                    Ring(value: n == .potassium ? 0.62 : n == .sodium ? 0.48 : 0.71, color: n.color, size: 86) { ElementTile(n: n, size: 30) }
                }
            }.report()
        default:
            KidneyMark(size: 170)
        }
    }
    private func row(_ n: String, _ l: Level) -> some View {
        HStack { Text(L(n)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink); Spacer()
            Text(verbatim: "K").font(Theme.mono(12)).foregroundStyle(Theme.dim); LevelDot(level: l)
            Text(LocalizedStringKey(l.titleKey)).font(.caption.bold()).foregroundStyle(l.color).frame(width: 64, alignment: .leading) }
    }
}

/// Progress ring with content in the middle.
struct Ring<C: View>: View {
    let value: Double
    let color: Color
    var size: CGFloat = 90
    @ViewBuilder let center: () -> C
    var body: some View {
        ZStack {
            Circle().stroke(Theme.rule, lineWidth: size * 0.1)
            Circle().trim(from: 0, to: min(1, value)).stroke(value > 1 ? Theme.bad : color, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round)).rotationEffect(.degrees(-90))
            center()
        }
        .frame(width: size, height: size)
    }
}
