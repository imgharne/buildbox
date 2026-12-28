import SwiftUI

enum AppConfig {
    static let displayName = "Candle Cost"
    static let revenueCatAPIKey = "appl_TgkFuiKCXxCqlcvHwWSoKRWMqks"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let paywallTitle = "Price every pour with confidence."
    static let paywallSubtitle = "Wax, oils, fragrance, wicks and jars turned into cost per candle or bar, with wholesale and retail prices."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("flame.fill", "Cost per candle, melt or soap bar"),
        ("tag.fill", "Wholesale and retail prices for Etsy and markets"),
        ("drop.fill", "Fragrance load calculator"),
        ("flask.fill", "Soap lye calculator with superfat"),
        ("shippingbox.fill", "Jars, labels and packaging included"),
        ("square.stack.3d.up.fill", "Unlimited products and batches"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Log your supplies", text: "Wax, oils, fragrance, wicks and jars at the price you paid. Cost per ounce or gram, done."),
        .init(title: "Build a batch", text: "Add what goes into each pour, your time and packaging. See the cost of every candle or bar."),
        .init(title: "Know your prices", text: "Wholesale and retail prices with profit built in, ready for Etsy, markets and shops."),
    ]
}

enum AppKind {
    static let usesMachine = false
    static let showsWholesale = true
    static let productsTitle = "Products"
    static let productTitle = "Product"
    static let newProduct = "New product"
    static let productIcon = "flame.fill"
    static let pantryTitle = "Supplies"
    static let pantryIcon = "shippingbox.fill"
    static let materialTitle = "Supply"
    static let materialsTitle = "Materials"
    static let addMaterial = "Add supply"
    static let extrasTitle = "Packaging & extras"
    static let addExtra = "Add label, box or extra"
    static let machineTitle = ""
    static let namePlaceholder = "Product name (e.g. Lavender 8 oz tin)"
    static let emptyTitle = "No products yet"
    static let emptyText = "Add your first candle or soap batch and see the real cost of each one."
    static let perUnitLabel = "each"
    static let perUnitShort = "each"
    static let costPerUnit = "Cost each"
    static let priceLabel = "Suggested price each"
    static let eachShort = L("each")
    static let toolTitle: String? = "Calculators"
    static let toolIcon = "flask.fill"
    static func yieldText(_ n: Double) -> String { String(format: L("%d pieces"), Int(n)) }

    static func starter() -> CostData {
        var d = CostData(); d.settings.hourlyRate = 18; d.settings.overheadPercent = 8; d.settings.markup = 100
        let w = L("Wax & oils"), f = L("Fragrance & colour"), c = L("Wicks & vessels"), s = L("Soap making")
        d.materials = [
            Material(name: L("Soy wax"), category: w, packPrice: 54.99, packSize: 10, unit: .lb),
            Material(name: L("Coconut-apricot wax"), category: w, packPrice: 69.99, packSize: 10, unit: .lb),
            Material(name: L("Beeswax pellets"), category: w, packPrice: 24.99, packSize: 2, unit: .lb),
            Material(name: L("Fragrance oil"), category: f, packPrice: 21.99, packSize: 16, unit: .oz),
            Material(name: L("Candle dye chips"), category: f, packPrice: 6.99, packSize: 20, unit: .each),
            Material(name: L("Cotton wicks"), category: c, packPrice: 9.99, packSize: 100, unit: .each),
            Material(name: L("8 oz amber jar & lid"), category: c, packPrice: 32.99, packSize: 24, unit: .each),
            Material(name: L("4 oz tin"), category: c, packPrice: 14.99, packSize: 24, unit: .each),
            Material(name: L("Olive oil"), category: s, packPrice: 18.99, packSize: 3, unit: .l),
            Material(name: L("Coconut oil"), category: s, packPrice: 16.99, packSize: 54, unit: .oz),
            Material(name: L("Shea butter"), category: s, packPrice: 14.99, packSize: 2, unit: .lb),
            Material(name: L("Sodium hydroxide (lye)"), category: s, packPrice: 12.99, packSize: 2, unit: .lb),
        ]
        return d
    }
    static func demo() -> CostData {
        var d = starter()
        func m(_ n: String) -> UUID { d.materials.first { $0.name == L(n) }!.id }
        var p1 = Product(name: L("Lavender soy candle, 8 oz jar"), yield: 12, laborMinutes: 75, favorite: true)
        p1.usages = [Usage(materialID: m("Soy wax"), amount: 72, unit: .oz), Usage(materialID: m("Fragrance oil"), amount: 7.2, unit: .oz), Usage(materialID: m("Cotton wicks"), amount: 12, unit: .each), Usage(materialID: m("8 oz amber jar & lid"), amount: 12, unit: .each)]
        p1.extras = [Extra(name: L("Label"), amount: 0.35, perUnit: true), Extra(name: L("Gift box"), amount: 0.9, perUnit: true)]
        var p2 = Product(name: L("Vanilla tins, 4 oz"), yield: 24, laborMinutes: 90)
        p2.usages = [Usage(materialID: m("Coconut-apricot wax"), amount: 80, unit: .oz), Usage(materialID: m("Fragrance oil"), amount: 8, unit: .oz), Usage(materialID: m("Cotton wicks"), amount: 24, unit: .each), Usage(materialID: m("4 oz tin"), amount: 24, unit: .each)]
        p2.extras = [Extra(name: L("Label"), amount: 0.25, perUnit: true)]
        var p3 = Product(name: L("Olive & shea soap bars"), yield: 10, laborMinutes: 60)
        p3.usages = [Usage(materialID: m("Olive oil"), amount: 600, unit: .ml), Usage(materialID: m("Coconut oil"), amount: 250, unit: .g), Usage(materialID: m("Shea butter"), amount: 100, unit: .g), Usage(materialID: m("Sodium hydroxide (lye)"), amount: 140, unit: .g), Usage(materialID: m("Fragrance oil"), amount: 1, unit: .oz)]
        p3.extras = [Extra(name: L("Belly band label"), amount: 0.3, perUnit: true)]
        var p4 = Product(name: L("Beeswax tealights"), yield: 30, laborMinutes: 40)
        p4.usages = [Usage(materialID: m("Beeswax pellets"), amount: 450, unit: .g), Usage(materialID: m("Cotton wicks"), amount: 30, unit: .each)]
        d.products = [p1, p2, p3, p4]
        return d
    }
}

/// Fragrance load and soap lye calculators.
struct ToolView: View {
    @State private var seg = 0
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("", selection: $seg) { Text("Fragrance load").tag(0); Text("Soap lye").tag(1) }.pickerStyle(.segmented)
                    if seg == 0 { FragranceCalc() } else { LyeCalc() }
                }.padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Calculators")
        }
    }
}

struct FragranceCalc: View {
    @State private var fill: Double = 8
    @State private var count: Double = 12
    @State private var load: Double = 10
    @State private var ounces = true
    var body: some View {
        let total = fill * count
        let wax = total / (1 + load / 100)
        let fo = total - wax
        let u = ounces ? "oz" : "g"
        VStack(alignment: .leading, spacing: 12) {
            Picker("", selection: $ounces) { Text(verbatim: "oz").tag(true); Text(verbatim: "g").tag(false) }.pickerStyle(.segmented).frame(width: 140)
            field(String(format: L("Fill weight per container (%@)"), u), $fill)
            field("Number of containers", $count)
            field("Fragrance load %", $load)
            Divider()
            result("Wax", wax, u); result("Fragrance oil", fo, u); result("Total pour", total, u)
            Text("Check the maximum fragrance load your wax supplier recommends (often 6–12%).").font(.caption).foregroundStyle(Theme.dim)
        }.padding(16).panel()
    }
    private func field(_ l: String, _ b: Binding<Double>) -> some View {
        HStack { Text(LocalizedStringKey(l)); Spacer(); TextField("0", value: b, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90).font(Theme.mono(16)) }.foregroundStyle(Theme.ink)
    }
    private func result(_ l: LocalizedStringKey, _ v: Double, _ u: String) -> some View {
        HStack { Text(l).font(.headline); Spacer(); Text(verbatim: "\(v.formatted(.number.precision(.fractionLength(1)))) \(u)").font(Theme.display(22)).foregroundStyle(Theme.accent) }.foregroundStyle(Theme.ink)
    }
}

struct LyeCalc: View {
    struct Oil: Identifiable { let id: String; let sap: Double }   // NaOH SAP values
    private let oils: [Oil] = [Oil(id: "Olive oil", sap: 0.135), Oil(id: "Coconut oil", sap: 0.183), Oil(id: "Palm oil", sap: 0.142), Oil(id: "Shea butter", sap: 0.128), Oil(id: "Castor oil", sap: 0.128),
                               Oil(id: "Sweet almond oil", sap: 0.136), Oil(id: "Cocoa butter", sap: 0.137), Oil(id: "Sunflower oil", sap: 0.134), Oil(id: "Avocado oil", sap: 0.133), Oil(id: "Lard", sap: 0.138)]
    @State private var grams: [String: Double] = ["Olive oil": 600, "Coconut oil": 250, "Shea butter": 100, "Castor oil": 50]
    @State private var superfat: Double = 5
    @State private var waterRatio: Double = 2.3
    var body: some View {
        let lye = oils.reduce(0) { $0 + (grams[$1.id] ?? 0) * $1.sap } * (1 - superfat / 100)
        let oilTotal = grams.values.reduce(0, +)
        VStack(alignment: .leading, spacing: 12) {
            Text("Oils (g)").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Theme.dim)
            ForEach(oils) { o in
                HStack { Text(LocalizedStringKey(o.id)); Spacer()
                    TextField("0", value: Binding(get: { grams[o.id] ?? 0 }, set: { grams[o.id] = $0 }), format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80).font(Theme.mono(15)) }
            }
            Divider()
            HStack { Text("Superfat %"); Spacer(); Stepper(value: $superfat, in: 0...20) { Text(verbatim: "\(Int(superfat))%").font(Theme.mono(15)) }.fixedSize() }
            HStack { Text("Water : lye ratio"); Spacer(); Stepper(value: $waterRatio, in: 1.5...3, step: 0.1) { Text(verbatim: String(format: "%.1f : 1", waterRatio)).font(Theme.mono(15)) }.fixedSize() }
            Divider()
            row("Total oils", oilTotal); row("Sodium hydroxide (lye)", lye); row("Water", lye * waterRatio)
            Text("Always double-check with a second lye calculator and wear gloves and eye protection. SAP values vary by supplier.").font(.caption).foregroundStyle(Theme.dim)
        }
        .foregroundStyle(Theme.ink).padding(16).panel()
    }
    private func row(_ l: LocalizedStringKey, _ v: Double) -> some View {
        HStack { Text(l).font(.headline); Spacer(); Text(verbatim: "\(v.formatted(.number.precision(.fractionLength(1)))) g").font(Theme.display(22)).foregroundStyle(Theme.accent) }
    }
}
