import SwiftUI

enum AppConfig {
    static let displayName = "Wash Invoice"
    static let revenueCatAPIKey = "appl_lWSrzevcijiBjjwIXvnRohxgxCT"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Measure it. Quote it. Get paid."
    static let paywallSubtitle = "Square-foot estimates and clean invoices for pressure washing and soft washing pros."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("ruler", "Price by square foot with a built-in measure tool"),
        ("bolt.fill", "Quick-add driveways, house washes, decks and roofs"),
        ("signature", "Customer signs the estimate on your phone"),
        ("paperplane.fill", "Branded PDF estimates and invoices"),
        ("house.fill", "Customers and properties with job history"),
        ("dollarsign.circle.fill", "Payments, deposits and unpaid totals"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Quote by the square foot", text: "Measure length × width, pick the surface and the price is set. Driveways, siding, decks, roofs."),
        .init(title: "Signed before you spray", text: "Show the estimate, get the customer's signature and start the job with no surprises."),
        .init(title: "Invoice from the driveway", text: "Turn the estimate into a branded invoice, send the PDF and record the payment on the spot."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { ShopStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { ShopStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = ShopStore.shared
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
            Group {
                if ProcessInfo.processInfo.arguments.contains("-pdfPreview") { PDFPreviewScreen() } else { JobsView() }
            }.tabItem { Label("Jobs", systemImage: "wrench.and.screwdriver.fill") }.tag(0)
            CustomersView().tabItem { Label("Customers", systemImage: "person.2.fill") }.tag(1)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(2)
        }
    }
}

struct AppSettingsSections: View {
    var body: some View {
        Section("Shop") {
            NavigationLink { ShopSettingsView() } label: { Label("Shop profile, rates & taxes", systemImage: "building.2.fill") }
            NavigationLink { PresetsView() } label: { Label("Quick-add jobs", systemImage: "bolt.fill") }
        }
    }
}

struct PaywallHero: View {
    var body: some View { ShopMark(size: 170) }
}

struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0:
            VStack(alignment: .leading, spacing: 10) {
                line("drop.fill", L("House siding soft wash"), "2,400 sq ft", Theme.primary)
                line("drop.fill", L("Driveway surface cleaning"), "620 sq ft", Theme.primary)
                line("drop.fill", L("Deck cleaning"), "230 sq ft", Theme.primary)
                Rectangle().fill(Theme.chrome).frame(height: 1)
                HStack { Text("Total").font(Theme.display(22)); Spacer(); Text(verbatim: "$762.30").font(Theme.mono(22, .bold)) }.foregroundStyle(Theme.ink)
            }
            .frame(width: 300).drawer()
        case 1:
            VStack(spacing: 10) {
                StatusTag(status: .approved).scaleEffect(1.4).padding(.bottom, 6)
                Image(systemName: "signature").font(.system(size: 80)).foregroundStyle(Theme.ink)
                    .frame(width: 280, height: 130).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 14))
            }
        default:
            PaywallHero()
        }
    }
    private func line(_ i: String, _ t: String, _ v: String, _ c: Color) -> some View {
        HStack { Image(systemName: i).foregroundStyle(c).frame(width: 22); Text(verbatim: t).font(.subheadline); Spacer(); Text(verbatim: v).font(Theme.mono(14)) }
            .foregroundStyle(Theme.ink)
    }
}

import PDFKit
/// Screenshot helper: shows the first repair order as its PDF.
struct PDFPreviewScreen: View {
    @EnvironmentObject var store: ShopStore
    var body: some View {
        NavigationStack {
            Group {
                if let j = store.jobs.first(where: { $0.status == .invoiced }) ?? store.jobs.first, let u = InvoicePDF.make(j, store: store) {
                    PDFKitView(url: u)
                } else { Color.clear }
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Share PDF").navigationBarTitleDisplayMode(.inline)
        }
    }
}
struct PDFKitView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true; v.document = PDFDocument(url: url); v.backgroundColor = UIColor(Theme.bg); return v
    }
    func updateUIView(_ v: PDFView, context: Context) {}
}
