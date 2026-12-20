import SwiftUI

enum AppConfig {
    static let displayName = "Custody Tracker"
    static let revenueCatAPIKey = "appl_ZZCcpFCNHWatFBRMDmiUfyoJQEH"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Two homes, one clear record."
    static let paywallSubtitle = "The custody schedule, every handoff, shared expenses and notes, kept in one place you control."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("calendar", "Custody calendar with 2-2-3, 7-7, 2-2-5-5 and more"),
        ("arrow.left.arrow.right", "Swaps and holiday changes in one tap"),
        ("clock.badge.checkmark", "Handoff log: on time, late or no-show"),
        ("dollarsign.circle", "Shared expenses with automatic split"),
        ("note.text", "Dated journal for communication and incidents"),
        ("doc.richtext", "PDF report for your lawyer or mediator"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Know whose day it is", text: "Pick your parenting plan and the calendar colours every day for each home, with swaps and holidays on top."),
        .init(title: "Log every handoff", text: "Record the time, place and whether it was on time. Facts, not memories."),
        .init(title: "Split costs fairly", text: "Track shared expenses, see who owes what and export a clean report when you need it."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { CustodyStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { CustodyStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = CustodyStore.shared
    func body(content: Content) -> some View { content.environmentObject(store).preferredColorScheme(.light).tint(Theme.ink) }
}

struct MainTabView: View {
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()
    var body: some View {
        TabView(selection: $tab) {
            CalendarView().tabItem { Label("Calendar", systemImage: "calendar") }.tag(0)
            LogView().tabItem { Label("Log", systemImage: "list.bullet.clipboard") }.tag(1)
            ExpensesView().tabItem { Label("Expenses", systemImage: "dollarsign.circle") }.tag(2)
            Group {
                if ProcessInfo.processInfo.arguments.contains("-pdfPreview") { ReportPreviewScreen() } else { SettingsView() }
            }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
    }
}

struct AppSettingsSections: View {
    var body: some View {
        Section("Family") {
            NavigationLink { FamilySettingsView() } label: { Label("Parents, children & plan", systemImage: "person.2.fill") }
            NavigationLink { ReportView() } label: { Label("Export PDF report", systemImage: "doc.richtext") }
        }
    }
}

struct PaywallHero: View { var body: some View { HomesMark(size: 170).padding(.top, 20) } }

struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0:
            MiniMonth().frame(width: 300).paper()
        case 1:
            VStack(alignment: .leading, spacing: 10) {
                row("Fri 6:02 PM", "Lincoln Elementary", .onTime)
                row("Tue 6:25 PM", "Alex's apartment", .late)
                row("Sun 5:58 PM", "Lincoln Elementary", .onTime)
            }.frame(width: 300).paper(tilt: 4)
        default:
            HomesMark(size: 170)
        }
    }
    private func row(_ t: String, _ p: String, _ s: HandoffStatus) -> some View {
        HStack { VStack(alignment: .leading) { Text(verbatim: t).font(.subheadline.bold()); Text(verbatim: p).font(.caption).foregroundStyle(Theme.dim) }
            Spacer(); Text(s.title).font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 4).background(s.color.opacity(0.18)).foregroundStyle(s.color).clipShape(Capsule()) }
            .foregroundStyle(Theme.ink)
    }
}

/// Decorative two-week strip used on onboarding.
struct MiniMonth: View {
    var body: some View {
        let c = Pattern.twoTwoThree.cycle(custom: [])
        VStack(spacing: 6) {
            ForEach(0..<2, id: \.self) { w in
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { d in
                        RoundedRectangle(cornerRadius: 6).fill(c[w * 7 + d] == 0 ? Theme.parentA : Theme.parentB)
                            .frame(height: 34).overlay(Text(verbatim: "\(w * 7 + d + 3)").font(.caption.bold()).foregroundStyle(.white))
                    }
                }
            }
        }
    }
}
