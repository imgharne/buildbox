import SwiftUI

enum AppConfig {
    static let displayName = "Print Cost"
    static let revenueCatAPIKey = "appl_ecSzhaWGGBlsZGFSnUSIcGZlMZP"
    static let entitlementID = "premium"
    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let paywallTitle = "Every gram and every hour, priced."
    static let paywallSubtitle = "Filament, electricity, printer wear, failed prints and your time turned into a selling price."
    static func paywallNote() -> String? { nil }
    static let premiumFeatures: [(String, String)] = [
        ("cube.fill", "Cost per print and per part on the plate"),
        ("bolt.fill", "Electricity from printer watts and your kWh price"),
        ("gearshape.2.fill", "Printer wear and failure rate built in"),
        ("scissors", "Post-processing time and hardware"),
        ("tray.full.fill", "Filament and resin library"),
        ("tag.fill", "Selling price with your markup"),
    ]
    static let onboardingPages: [OnboardingPage] = [
        .init(title: "Add your filament", text: "Spool price and weight once. PLA, PETG, TPU or resin, the cost per gram is ready."),
        .init(title: "Price the print", text: "Grams from the slicer, print time, power and failure rate. Nothing left out."),
        .init(title: "Sell with margin", text: "Your time for support removal and sanding, plus markup, gives a price per part."),
    ]
}

enum AppKind {
    static let usesMachine = true
    static let showsWholesale = false
    static let productsTitle = "Prints"
    static let productTitle = "Print job"
    static let newProduct = "New print"
    static let productIcon = "cube.fill"
    static let pantryTitle = "Filament"
    static let pantryIcon = "tray.full.fill"
    static let materialTitle = "Material"
    static let materialsTitle = "Filament & materials"
    static let addMaterial = "Add filament or part"
    static let extrasTitle = "Hardware & shipping"
    static let addExtra = "Add magnets, inserts, box…"
    static let machineTitle = "Printer"
    static let namePlaceholder = "Print name (e.g. Articulated dragon)"
    static let emptyTitle = "No prints yet"
    static let emptyText = "Add a print with the grams and time from your slicer to see its true cost."
    static let perUnitLabel = "per part"
    static let perUnitShort = "per part"
    static let costPerUnit = "Cost per part"
    static let priceLabel = "Suggested price per part"
    static let eachShort = L("per part")
    static let toolTitle: String? = nil
    static let toolIcon = ""
    static func yieldText(_ n: Double) -> String { String(format: L("%d parts on the plate"), Int(n)) }

    static func starter() -> CostData {
        var d = CostData(); d.settings.hourlyRate = 25; d.settings.overheadPercent = 5; d.settings.markup = 60
        d.settings.watts = 120; d.settings.kwhPrice = 0.16; d.settings.wearPerHour = 0.25; d.settings.failurePercent = 5
        let f = L("Filament"), r = L("Resin"), h = L("Hardware")
        d.materials = [
            Material(name: L("PLA, 1 kg spool"), category: f, packPrice: 19.99, packSize: 1, unit: .kg),
            Material(name: L("PLA silk, 1 kg"), category: f, packPrice: 24.99, packSize: 1, unit: .kg),
            Material(name: L("PETG, 1 kg spool"), category: f, packPrice: 21.99, packSize: 1, unit: .kg),
            Material(name: L("TPU 95A, 1 kg"), category: f, packPrice: 29.99, packSize: 1, unit: .kg),
            Material(name: L("ABS, 1 kg spool"), category: f, packPrice: 22.99, packSize: 1, unit: .kg),
            Material(name: L("Standard resin, 1 L"), category: r, packPrice: 29.99, packSize: 1, unit: .l),
            Material(name: L("Isopropyl alcohol"), category: r, packPrice: 12.99, packSize: 1, unit: .l),
            Material(name: L("Neodymium magnets 6×3 mm"), category: h, packPrice: 9.99, packSize: 100, unit: .each),
            Material(name: L("M3 heat-set inserts"), category: h, packPrice: 8.99, packSize: 100, unit: .each),
        ]
        return d
    }
    static func demo() -> CostData {
        var d = starter()
        func m(_ n: String) -> UUID { d.materials.first { $0.name == L(n) }!.id }
        func mach(_ h: Double) -> Machine { Machine(hours: h, watts: 120, kwhPrice: 0.16, wearPerHour: 0.25, failurePercent: 5) }
        var p1 = Product(name: L("Articulated dragon (silk)"), yield: 1, laborMinutes: 15, machine: mach(9.5), favorite: true)
        p1.usages = [Usage(materialID: m("PLA silk, 1 kg"), amount: 142, unit: .g)]
        p1.extras = [Extra(name: L("Shipping box"), amount: 1.2)]
        var p2 = Product(name: L("Phone stands, full plate"), yield: 6, laborMinutes: 10, machine: mach(7))
        p2.usages = [Usage(materialID: m("PETG, 1 kg spool"), amount: 290, unit: .g)]
        var p3 = Product(name: L("Magnetic knife holder"), yield: 1, laborMinutes: 20, machine: mach(5.2))
        p3.usages = [Usage(materialID: m("PLA, 1 kg spool"), amount: 168, unit: .g), Usage(materialID: m("Neodymium magnets 6×3 mm"), amount: 12, unit: .each)]
        var p4 = Product(name: L("Resin miniatures, 8 per plate"), yield: 8, laborMinutes: 45, machine: Machine(hours: 3.5, watts: 60, kwhPrice: 0.16, wearPerHour: 0.4, failurePercent: 10))
        p4.usages = [Usage(materialID: m("Standard resin, 1 L"), amount: 85, unit: .ml), Usage(materialID: m("Isopropyl alcohol"), amount: 50, unit: .ml)]
        d.products = [p1, p2, p3, p4]
        return d
    }
}

struct ToolView: View { var body: some View { EmptyView() } }
