import SwiftUI

enum AppConfig {
    static let displayName = "Time Tracker"
    /// RevenueCat → Project → API keys → public App Store key (appl_…)
    static let revenueCatAPIKey = "appl_WxlTwzIflNPUAPGNBGQkMgkyzFk"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://sites.google.com/view/time-tracker-track-your-time/privacy-policy/")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Get paid for every minute"
    static let paywallSubtitle = "Track billable hours, see what you earned and send invoices in seconds."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("timer", "One-tap time clock for every project"),
        ("dollarsign.circle", "Hourly rates and live earnings"),
        ("doc.text", "PDF invoices and timesheets"),
        ("chart.bar.xaxis", "Weekly and monthly reports"),
        ("square.and.arrow.up", "CSV export for your accountant"),
        ("lock.shield", "Private: no account, data stays on your phone"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Punch in with one tap", text: "Start the clock on any project. It keeps running even if you close the app."),
        .init(title: "See what you earned", text: "Set an hourly rate per project and watch your earnings add up, day by day."),
        .init(title: "Invoice in seconds", text: "Turn your hours into a clean PDF invoice or timesheet and send it to your client."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) {
        if args.contains("-demoData") { TimeStore.shared.loadDemo() }
    }
    @MainActor static func deleteAllData() { TimeStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = TimeStore.shared
    func body(content: Content) -> some View {
        content.environmentObject(store).preferredColorScheme(.light).tint(Theme.primary)
    }
}

struct MainTabView: View {
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()
    var body: some View {
        TabView(selection: $tab) {
            ClockView().tabItem { Label("Clock", systemImage: "clock.fill") }.tag(0)
            ReportsView().tabItem { Label("Reports", systemImage: "chart.bar.fill") }.tag(1)
            ProjectsView().tabItem { Label("Projects", systemImage: "folder.fill") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
        }
    }
}

struct AppSettingsSections: View {
    @EnvironmentObject var store: TimeStore
    var body: some View {
        Section("Invoices") {
            TextField("Your name", text: $store.profile.name)
            TextField("Business name", text: $store.profile.business)
            TextField("Email", text: $store.profile.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
            TextField("Address", text: $store.profile.address, axis: .vertical)
            TextField("Currency (e.g. USD)", text: $store.profile.currency).textInputAutocapitalization(.characters)
            TextField("Invoice prefix", text: $store.profile.invoicePrefix)
            Stepper(String(format: L("Next invoice #%d"), store.profile.nextInvoice), value: $store.profile.nextInvoice, in: 1...99999)
            HStack { Text("Tax %"); Spacer(); TextField("0", value: $store.profile.taxPercent, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80) }
            TextField("Payment note", text: $store.profile.paymentNote, axis: .vertical)
        }
        Section("Time") {
            Picker("Round entries up to", selection: $store.profile.roundingMinutes) {
                Text("No rounding").tag(0); Text("6 minutes").tag(6); Text("15 minutes").tag(15)
            }
        }
    }
}

/// Paywall hero: a punched time card.
struct PaywallHero: View {
    var body: some View {
        VStack(spacing: 6) {
            Stamp(text: "Time card", color: Theme.primary)
            Text("8:42:15").font(Theme.digits(44)).foregroundStyle(Theme.ink)
            HStack(spacing: 6) { ForEach(0..<7, id: \.self) { i in RoundedRectangle(cornerRadius: 2).fill(i < 5 ? Theme.primary : Theme.ink.opacity(0.15)).frame(width: 22, height: 10) } }
        }
        .padding(.horizontal, 30).padding(.vertical, 16).punchCard()
        .rotationEffect(.degrees(-3))
    }
}

/// Onboarding illustrations built from the app's own UI pieces.
struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0:
            VStack(spacing: 8) {
                Stamp(text: "On the clock", color: Theme.primary)
                Text("1:22:07").font(Theme.digits(56)).foregroundStyle(Theme.ink)
                Text("Brand website").font(.headline).foregroundStyle(Theme.ink)
            }.padding(24).frame(maxWidth: 320).punchCard().rotationEffect(.degrees(-2))
        case 1:
            VStack(alignment: .leading, spacing: 10) {
                Stamp(text: "This week")
                ForEach([("Mon", 0.6), ("Tue", 0.9), ("Wed", 0.75), ("Thu", 1.0), ("Fri", 0.5)], id: \.0) { d, v in
                    HStack { Text(LocalizedStringKey(d)).font(Theme.digits(12)).frame(width: 34, alignment: .leading); RoundedRectangle(cornerRadius: 2).fill(Theme.primary).frame(width: 200 * v, height: 14); Spacer() }
                }
                Text("$2,415.50").font(Theme.digits(30)).foregroundStyle(Theme.primary)
            }.padding(22).frame(maxWidth: 320).punchCard().rotationEffect(.degrees(2))
        default:
            VStack(alignment: .leading, spacing: 8) {
                Text("INVOICE").font(Theme.display(28)).foregroundStyle(Theme.ink)
                Text("JL-0024").font(Theme.digits(12)).foregroundStyle(Theme.ink.opacity(0.6))
                Divider()
                HStack { Text("Brand website"); Spacer(); Text("$1,020.00") }.font(.footnote)
                HStack { Text("Client calls"); Spacer(); Text("$180.00") }.font(.footnote)
                Divider()
                HStack { Text("Total due").bold(); Spacer(); Text("$1,200.00").font(Theme.digits(16)).foregroundStyle(Theme.primary) }
            }.padding(22).frame(maxWidth: 320).themedCard().rotationEffect(.degrees(-2))
        }
    }
}
