import SwiftUI

enum AppConfig {
    static let displayName = "Repair Invoice"
    static let revenueCatAPIKey = "appl_GFuugbUqSETGvBCUxXBySmPopRM"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!

    static let paywallTitle = "Write the estimate. Get paid faster."
    static let paywallSubtitle = "Repair orders, estimates and invoices for auto repair shops and mobile mechanics, right from your phone."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("doc.text.fill", "Unlimited estimates and invoices"),
        ("wrench.and.screwdriver.fill", "Labor hours, parts, fees, taxes and shop supplies"),
        ("bolt.fill", "Quick-add common jobs like brakes and oil changes"),
        ("signature", "Customer signature for approval"),
        ("paperplane.fill", "Professional PDF with your logo"),
        ("car.side.fill", "Customer and vehicle history with VIN"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Repair orders in minutes", text: "Pick the customer and vehicle, add labor hours and parts, and the totals, tax and shop supplies add up for you."),
        .init(title: "Approved on the spot", text: "Show the estimate, let the customer sign on your phone and start the work."),
        .init(title: "Invoice, send, get paid", text: "Turn the estimate into an invoice, send a clean PDF with your logo and record payments."),
    ]
}

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { ShopStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { ShopStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = ShopStore.shared
    func body(content: Content) -> some View { content.environmentObject(store).preferredColorScheme(.dark).tint(Theme.primary) }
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
                line("wrench.and.screwdriver.fill", "Front brake pads & rotors", "2.1 h", Theme.amber)
                line("gearshape.2.fill", "Ceramic pads (front)", "$64.99", Theme.ink)
                line("gearshape.2.fill", "Rotor ×2", "$179.98", Theme.ink)
                Rectangle().fill(Theme.chrome).frame(height: 1)
                HStack { Text("Total").font(Theme.display(24)); Spacer(); Text(verbatim: "$531.40").font(Theme.mono(22, .bold)) }.foregroundStyle(Theme.ink)
            }
            .frame(width: 300).drawer()
        case 1:
            VStack(spacing: 10) {
                StatusTag(status: .approved).scaleEffect(1.4).padding(.bottom, 6)
                Image(systemName: "signature").font(.system(size: 80)).foregroundStyle(.black)
                    .frame(width: 280, height: 130).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 8))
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
