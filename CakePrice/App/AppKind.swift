import SwiftUI

enum AppConfig {
    static let displayName = "Cake Price"
    static let revenueCatAPIKey = "appl_wOFwqBiDsFNnyZXleMEWxvSgfjf"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let paywallTitle = "Know exactly what to charge."
    static let paywallSubtitle = "Ingredient costs, your time and boxes added up into a fair price for every cake, cupcake and cookie."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("basket.fill", "Ingredient pantry with real package prices"),
        ("birthday.cake.fill", "Unlimited recipes and price quotes"),
        ("clock.fill", "Pay yourself for every hour"),
        ("shippingbox.fill", "Boxes, boards and toppers included"),
        ("chart.pie.fill", "Price per cake and per serving"),
        ("square.grid.3x3.fill", "Servings guide for round and sheet cakes"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Stock your pantry", text: "Enter what you paid for flour, butter, sugar and the rest. The cost per gram or cup is worked out for you."),
        .init(title: "Build the recipe", text: "Add ingredients, your decorating time and the box. See the true cost of every bake."),
        .init(title: "Charge with confidence", text: "Get a price with your profit built in, per cake and per serving. No more guessing."),
    ]
}

enum AppKind {
    static let usesMachine = false
    static let showsWholesale = false
    static let productsTitle = "Recipes"
    static let productTitle = "Recipe"
    static let newProduct = "New recipe"
    static let productIcon = "birthday.cake.fill"
    static let pantryTitle = "Pantry"
    static let pantryIcon = "basket.fill"
    static let materialTitle = "Ingredient"
    static let materialsTitle = "Ingredients"
    static let addMaterial = "Add ingredient"
    static let extrasTitle = "Boxes, boards & extras"
    static let addExtra = "Add box, board or topper"
    static let machineTitle = ""
    static let namePlaceholder = "Recipe name (e.g. Vanilla 8\" round)"
    static let emptyTitle = "No recipes yet"
    static let emptyText = "Add your first cake and see what it really costs to make."
    static let perUnitLabel = "per serving"
    static let perUnitShort = "per serving"
    static let costPerUnit = "Cost per serving"
    static let priceLabel = "Suggested price per serving"
    static let eachShort = L("per serving")
    static let toolTitle: String? = "Servings"
    static let toolIcon = "square.grid.3x3.fill"
    static func yieldText(_ n: Double) -> String { String(format: L("%d servings"), Int(n)) }

    static func starter() -> CostData {
        var d = CostData(); d.settings.hourlyRate = 20; d.settings.overheadPercent = 10; d.settings.markup = 35
        let b = L("Baking"), da = L("Dairy & eggs"), dec = L("Decorating")
        d.materials = [
            Material(name: L("All-purpose flour"), category: b, packPrice: 4.29, packSize: 5, unit: .lb),
            Material(name: L("Granulated sugar"), category: b, packPrice: 3.99, packSize: 4, unit: .lb),
            Material(name: L("Powdered sugar"), category: b, packPrice: 2.79, packSize: 2, unit: .lb),
            Material(name: L("Baking powder"), category: b, packPrice: 2.49, packSize: 8.1, unit: .oz),
            Material(name: L("Cocoa powder"), category: b, packPrice: 4.99, packSize: 8, unit: .oz),
            Material(name: L("Vanilla extract"), category: b, packPrice: 8.99, packSize: 2, unit: .flOz),
            Material(name: L("Unsalted butter"), category: da, packPrice: 5.49, packSize: 1, unit: .lb),
            Material(name: L("Large eggs"), category: da, packPrice: 4.49, packSize: 12, unit: .each),
            Material(name: L("Whole milk"), category: da, packPrice: 3.89, packSize: 1, unit: .l),
            Material(name: L("Heavy cream"), category: da, packPrice: 4.29, packSize: 16, unit: .flOz),
            Material(name: L("Fondant"), category: dec, packPrice: 9.99, packSize: 24, unit: .oz),
            Material(name: L("Sprinkles"), category: dec, packPrice: 3.99, packSize: 3.5, unit: .oz),
            Material(name: L("Gel food colour"), category: dec, packPrice: 2.99, packSize: 0.75, unit: .oz),
        ]
        return d
    }
    static func demo() -> CostData {
        var d = starter()
        func m(_ n: String) -> UUID { d.materials.first { $0.name == L(n) }!.id }
        var p1 = Product(name: L("Vanilla buttercream, 8\" round, 2 layers"), yield: 20, laborMinutes: 150, favorite: true)
        p1.usages = [Usage(materialID: m("All-purpose flour"), amount: 375, unit: .g), Usage(materialID: m("Granulated sugar"), amount: 400, unit: .g), Usage(materialID: m("Unsalted butter"), amount: 450, unit: .g),
                     Usage(materialID: m("Large eggs"), amount: 4, unit: .each), Usage(materialID: m("Whole milk"), amount: 1, unit: .cup), Usage(materialID: m("Powdered sugar"), amount: 600, unit: .g),
                     Usage(materialID: m("Vanilla extract"), amount: 3, unit: .tsp), Usage(materialID: m("Baking powder"), amount: 12, unit: .g)]
        p1.extras = [Extra(name: L("Cake box 10\""), amount: 2.5), Extra(name: L("Cake board"), amount: 1.2), Extra(name: L("Topper"), amount: 4)]
        var p2 = Product(name: L("Chocolate cupcakes"), yield: 24, laborMinutes: 90)
        p2.usages = [Usage(materialID: m("All-purpose flour"), amount: 250, unit: .g), Usage(materialID: m("Cocoa powder"), amount: 65, unit: .g), Usage(materialID: m("Granulated sugar"), amount: 400, unit: .g), Usage(materialID: m("Large eggs"), amount: 2, unit: .each), Usage(materialID: m("Unsalted butter"), amount: 230, unit: .g), Usage(materialID: m("Powdered sugar"), amount: 480, unit: .g)]
        p2.extras = [Extra(name: L("Cupcake liners"), amount: 0.05, perUnit: true), Extra(name: L("Box of 12"), amount: 3)]
        var p3 = Product(name: L("Sugar cookies, decorated"), yield: 24, laborMinutes: 180)
        p3.usages = [Usage(materialID: m("All-purpose flour"), amount: 375, unit: .g), Usage(materialID: m("Unsalted butter"), amount: 230, unit: .g), Usage(materialID: m("Granulated sugar"), amount: 200, unit: .g), Usage(materialID: m("Powdered sugar"), amount: 480, unit: .g), Usage(materialID: m("Gel food colour"), amount: 0.2, unit: .oz)]
        p3.extras = [Extra(name: L("Cello bag & ribbon"), amount: 0.35, perUnit: true)]
        var p4 = Product(name: L("Fondant birthday cake, 2 tiers"), yield: 50, laborMinutes: 420)
        p4.usages = [Usage(materialID: m("All-purpose flour"), amount: 1000, unit: .g), Usage(materialID: m("Granulated sugar"), amount: 1200, unit: .g), Usage(materialID: m("Unsalted butter"), amount: 1200, unit: .g), Usage(materialID: m("Large eggs"), amount: 12, unit: .each), Usage(materialID: m("Fondant"), amount: 48, unit: .oz), Usage(materialID: m("Powdered sugar"), amount: 960, unit: .g)]
        p4.extras = [Extra(name: L("Cake drum 14\""), amount: 6), Extra(name: L("Dowels"), amount: 2), Extra(name: L("Tall cake box"), amount: 7)]
        d.products = [p1, p2, p3, p4]
        return d
    }
}

/// Servings guide: standard party servings for round, square and sheet cakes.
struct ToolView: View {
    @EnvironmentObject var store: CostStore
    @State private var perServing: Double = 4.5
    @State private var shape = 0
    private let round: [(Int, Int)] = [(6, 12), (7, 16), (8, 20), (9, 24), (10, 38), (12, 56), (14, 78)]
    private let square: [(Int, Int)] = [(6, 18), (8, 32), (10, 50), (12, 72)]
    private let sheet: [(String, Int)] = [("1/4 sheet (9×13\")", 24), ("1/2 sheet (11×15\")", 40), ("Full sheet (16×24\")", 96)]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your price per serving").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Theme.dim)
                        HStack {
                            TextField("0", value: $perServing, format: .number.precision(.fractionLength(2))).keyboardType(.decimalPad).font(Theme.display(34)).foregroundStyle(Theme.accent)
                            Stepper("", value: $perServing, in: 0...100, step: 0.25).labelsHidden()
                        }
                        Text("Tip: open a recipe to see its suggested price per serving, then use it here to quote any size.").font(.caption).foregroundStyle(Theme.dim)
                    }.padding(16).panel()
                    Picker("", selection: $shape) { Text("Round").tag(0); Text("Square").tag(1); Text("Sheet").tag(2) }.pickerStyle(.segmented)
                    VStack(spacing: 0) {
                        if shape == 2 { ForEach(sheet, id: \.0) { row(L($0.0), $0.1) } }
                        else { ForEach(shape == 0 ? round : square, id: \.0) { row(String(format: L("%d\" · 4\" tall"), $0.0), $0.1) } }
                    }.panel()
                    Text("Party servings of about 1×2×4 inches. Wedding servings are smaller (1×1×4), so you get more of them.").font(.caption).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                }.padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Servings")
        }
    }
    private func row(_ t: String, _ n: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) { Text(verbatim: t).font(.subheadline.weight(.semibold)); Text(String(format: L("%d servings"), n)).font(.caption).foregroundStyle(Theme.dim) }
            Spacer()
            Text(verbatim: store.money(Double(n) * perServing)).font(Theme.mono(17, .bold)).foregroundStyle(Theme.ink)
        }
        .foregroundStyle(Theme.ink).padding(.horizontal, 16).padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1).padding(.horizontal, 16) }
    }
}
