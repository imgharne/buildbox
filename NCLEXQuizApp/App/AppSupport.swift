import SwiftUI

enum AppConfig {
    static let displayName = "NCLEX RN"
    static let revenueCatAPIKey = "appl_sEFvyOQSlFqojlenTxMRUdPSrtc"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://sites.google.com/view/nclex-rn-mastery-quiz/privacy-policy/")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Walk into your NCLEX ready"
    static let paywallSubtitle = "Practice every Client Needs category, learn from every rationale and know exactly where you stand."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("list.bullet.clipboard", "NCLEX-style questions with rationales"),
        ("checklist", "Select-all-that-apply practice"),
        ("timer", "75-question exam simulation"),
        ("gauge.with.needle", "Readiness score and weak-area drills"),
        ("chart.bar.fill", "Progress by Client Needs category"),
        ("bookmark.fill", "Bookmarks and question of the day"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Practice like the real exam", text: "NCLEX-style questions across all 8 Client Needs categories, including select-all-that-apply."),
        .init(title: "Learn from every answer", text: "Every question has a clear rationale, so you understand the why, not just the answer."),
        .init(title: "Know when you're ready", text: "Your readiness score and weak-area drills show you exactly what to study next."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { QuizStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { QuizStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = QuizStore.shared
    func body(content: Content) -> some View { content.environmentObject(store).preferredColorScheme(.light).tint(Theme.primary) }
}

struct MainTabView: View {
    @EnvironmentObject var store: QuizStore
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()
    var body: some View {
        TabView(selection: $tab) {
            Group {
                if ProcessInfo.processInfo.arguments.contains("-quiz") { QuizView(mode: .category(.pharm)) } else { StudyView() }
            }.tabItem { Label("Study", systemImage: "stethoscope") }.tag(0)
            ProgressTabView().tabItem { Label("Progress", systemImage: "chart.bar.fill") }.tag(1)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(2)
        }
    }
}

struct AppSettingsSections: View {
    var body: some View {
        Section("About the questions") {
            Text("Questions are original practice items written to the public NCLEX-RN test plan categories. NCLEX® is a registered trademark of NCSBN; this app is not affiliated with NCSBN.").font(.footnote)
            Link("NCSBN – NCLEX test plans", destination: URL(string: "https://www.nclex.com/test-plans.page")!)
        }
    }
}

struct PaywallHero: View {
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().stroke(Theme.primary.opacity(0.15), lineWidth: 12)
                Circle().trim(from: 0, to: 0.86).stroke(Theme.primary, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack(spacing: 0) { Text("86").font(Theme.display(34)).foregroundStyle(Theme.ink); Text("ready").font(.caption.bold()).foregroundStyle(Theme.primary) }
            }.frame(width: 120, height: 120)
            ECGLine().stroke(Theme.coral, lineWidth: 2).frame(width: 220, height: 28)
        }
    }
}

struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0:
            VStack(alignment: .leading, spacing: 10) {
                Text("Select all that apply.").font(.footnote.bold()).foregroundStyle(Theme.coral)
                ForEach(["Tremors", "Tachycardia", "Diaphoresis", "Bradycardia"], id: \.self) { o in
                    HStack { Image(systemName: o == "Bradycardia" ? "square" : "checkmark.square.fill").foregroundStyle(Theme.primary); Text(LocalizedStringKey(o)).foregroundStyle(Theme.ink) }
                }
            }.padding(22).frame(width: 290, alignment: .leading).themedCard()
        case 1:
            VStack(alignment: .leading, spacing: 8) {
                Label("Correct", systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(Theme.good)
                Text("Rationale").font(.caption.bold()).foregroundStyle(Theme.ink.opacity(0.6))
                Text("Digoxin is usually held if the apical pulse is below 60, and the provider is notified.").font(.subheadline).foregroundStyle(Theme.ink)
            }.padding(22).frame(width: 290, alignment: .leading).themedCard()
        default:
            PaywallHero()
        }
    }
}
