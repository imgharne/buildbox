import SwiftUI

enum AppConfig {
    static let displayName = "Detail Invoice"
    static let revenueCatAPIKey = "appl_yMvONMdngQjtbqqSACfikaDYULM"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Show the shine. Get paid."
    static let paywallSubtitle = "Quotes, invoices and before-and-after photos for mobile detailers."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("camera.fill", "Before & after photos with a reveal slider"),
        ("doc.richtext", "Invoices with the photos built in"),
        ("bolt.fill", "Packages: wash, interior, full detail, ceramic"),
        ("signature", "Customer signs on your phone"),
        ("car.2.fill", "Customers and vehicles with history"),
        ("dollarsign.circle.fill", "Deposits, payments and unpaid totals"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Quote in seconds", text: "Pick a package, add pet hair or headlights, and the total is ready while you're still at the car."),
        .init(title: "Let the photos sell it", text: "Shoot before and after. Customers drag the slider and see exactly what they paid for."),
        .init(title: "Invoice on the spot", text: "Send a branded PDF with the photos, take the payment and move to the next car."),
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
                line("sparkles", L("Full detail: interior & exterior"), "$225", Theme.primary)
                line("plus.circle.fill", L("Pet hair removal"), "$45", Theme.primary)
                line("plus.circle.fill", L("Headlight restoration"), "$60", Theme.primary)
                Rectangle().fill(Theme.chrome).frame(height: 1)
                HStack { Text("Total").font(Theme.display(22)); Spacer(); Text(verbatim: "$330.00").font(Theme.mono(22, .bold)) }.foregroundStyle(Theme.ink)
            }
            .frame(width: 300).drawer()
        case 1:
            CompareSlider(before: UIImage(data: ShopStore.demoPhoto(dirty: true)[0])!, after: UIImage(data: ShopStore.demoPhoto(dirty: false)[0])!)
                .frame(width: 300, height: 220).clipShape(RoundedRectangle(cornerRadius: 18))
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
