import SwiftUI
import Combine

// MARK: - Models

struct Customer: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    var phone = ""
    var email = ""
    var address = ""
}

struct Vehicle: Identifiable, Codable, Hashable {
    var id = UUID()
    var customerID: UUID
    var year = ""
    var make = ""
    var model = ""
    var vin = ""
    var plate = ""
    var color = ""
    var title: String { [year, make, model].filter { !$0.isEmpty }.joined(separator: " ").ifEmpty(L("Property")) }
}

enum LineKind: String, Codable, CaseIterable, Identifiable {
    case labor, part, fee
    var id: String { rawValue }
    var title: LocalizedStringKey { switch self { case .labor: "Service"; case .part: "Material"; case .fee: "Fee" } }
    var icon: String { switch self { case .labor: "drop.fill"; case .part: "gearshape.2.fill"; case .fee: "doc.text.fill" } }
}

struct LineItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: LineKind = .labor
    var title = ""
    var partNumber = ""
    var quantity: Double = 1     // hours for labor
    var unitPrice: Double = 0    // rate for labor
    var taxable = true
    var total: Double { (quantity * unitPrice * 100).rounded() / 100 }
}

struct Payment: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var amount: Double = 0
    var method = "Card"
}

enum JobStatus: String, Codable, CaseIterable, Identifiable {
    case estimate, approved, inProgress, invoiced, paid
    var id: String { rawValue }
    var title: LocalizedStringKey {
        switch self { case .estimate: "Estimate"; case .approved: "Approved"; case .inProgress: "In progress"; case .invoiced: "Invoiced"; case .paid: "Paid" }
    }
    var titleKey: String { switch self { case .estimate: "Estimate"; case .approved: "Approved"; case .inProgress: "In progress"; case .invoiced: "Invoiced"; case .paid: "Paid" } }
    var color: Color {
        switch self { case .estimate: Theme.amber; case .approved: Color(red: 0.25, green: 0.52, blue: 0.95); case .inProgress: Color(red: 0.98, green: 0.85, blue: 0.30); case .invoiced: Theme.primary; case .paid: Theme.green }
    }
}

struct Job: Identifiable, Codable, Hashable {
    var id = UUID()
    var number: Int
    var created = Date()
    var customerID: UUID?
    var vehicleID: UUID?
    var mileageIn = ""
    var complaint = ""
    var notes = ""
    var recommendations = ""
    var status: JobStatus = .estimate
    var items: [LineItem] = []
    var payments: [Payment] = []
    var discount: Double = 0
    var signature: Data?
    var dueDate: Date?
}

struct ShopProfile: Codable, Hashable {
    var name = ""
    var address = ""
    var phone = ""
    var email = ""
    var license = ""
    var laborRate: Double = 0.2
    var partsTax: Double = 8.0      // %
    var laborTax: Double = 0        // %
    var suppliesPercent: Double = 0 // % of labor
    var suppliesCap: Double = 35
    var prefix = "PW-"
    var nextNumber = 1001
    var currency = Locale.current.currency?.identifier ?? "USD"
    var terms = "Payment due on completion. Prices are based on the measured area. We are not responsible for pre-existing damage, loose paint or oxidation revealed by cleaning."
    var logo: Data?
}

struct Preset: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var items: [LineItem]
}

struct Totals {
    var labor: Double = 0, parts: Double = 0, fees: Double = 0, supplies: Double = 0
    var discount: Double = 0, tax: Double = 0, total: Double = 0, paid: Double = 0
    var balance: Double { max(0, ((total - paid) * 100).rounded() / 100) }
    var subtotal: Double { labor + parts + fees + supplies }
}

extension String { func ifEmpty(_ s: String) -> String { isEmpty ? s : self } }

// MARK: - Store

@MainActor
final class ShopStore: ObservableObject {
    static let shared = ShopStore()

    @Published var customers: [Customer] = [] { didSet { save() } }
    @Published var vehicles: [Vehicle] = [] { didSet { save() } }
    @Published var jobs: [Job] = [] { didSet { save() } }
    @Published var shop = ShopProfile() { didSet { save() } }
    @Published var presets: [Preset] = [] { didSet { save() } }

    private var loading = true
    private var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("shop.json") }
    private struct Snap: Codable { var customers: [Customer]; var vehicles: [Vehicle]; var jobs: [Job]; var shop: ShopProfile; var presets: [Preset] }

    private init() {
        if let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snap.self, from: d) {
            customers = s.customers; vehicles = s.vehicles; jobs = s.jobs; shop = s.shop; presets = s.presets
        }
        if presets.isEmpty { presets = Self.defaultPresets(rate: shop.laborRate) }
        loading = false
    }
    private func save() {
        guard !loading else { return }
        if let d = try? JSONEncoder().encode(Snap(customers: customers, vehicles: vehicles, jobs: jobs, shop: shop, presets: presets)) {
            try? d.write(to: url, options: .atomic)
        }
    }

    // MARK: lookups
    func customer(_ id: UUID?) -> Customer? { customers.first { $0.id == id } }
    func vehicle(_ id: UUID?) -> Vehicle? { vehicles.first { $0.id == id } }
    func vehicles(of c: UUID) -> [Vehicle] { vehicles.filter { $0.customerID == c } }
    func jobs(of c: UUID) -> [Job] { jobs.filter { $0.customerID == c } }
    func number(_ j: Job) -> String { shop.prefix + String(j.number) }

    // MARK: edit
    func newJob() -> Job {
        let j = Job(number: shop.nextNumber)
        shop.nextNumber += 1
        return j
    }
    func upsert(_ j: Job) {
        if let i = jobs.firstIndex(where: { $0.id == j.id }) { jobs[i] = j } else { jobs.insert(j, at: 0) }
    }
    func delete(_ j: Job) { jobs.removeAll { $0.id == j.id } }
    func upsert(_ c: Customer) {
        if let i = customers.firstIndex(where: { $0.id == c.id }) { customers[i] = c } else { customers.append(c); customers.sort { $0.name < $1.name } }
    }
    func delete(_ c: Customer) {
        vehicles.removeAll { $0.customerID == c.id }
        customers.removeAll { $0.id == c.id }
    }
    func upsert(_ v: Vehicle) {
        if let i = vehicles.firstIndex(where: { $0.id == v.id }) { vehicles[i] = v } else { vehicles.append(v) }
    }
    func deleteAll() {
        loading = true
        customers = []; vehicles = []; jobs = []; shop = ShopProfile(); presets = Self.defaultPresets(rate: 0.2)
        loading = false
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: totals
    func totals(_ j: Job) -> Totals {
        var t = Totals()
        for it in j.items {
            switch it.kind { case .labor: t.labor += it.total; case .part: t.parts += it.total; case .fee: t.fees += it.total }
        }
        if shop.suppliesPercent > 0 && t.labor > 0 {
            t.supplies = min(shop.suppliesCap > 0 ? shop.suppliesCap : .infinity, (t.labor * shop.suppliesPercent).rounded() / 100)
        }
        t.discount = min(j.discount, t.subtotal)
        let taxableParts = j.items.filter { $0.kind == .part && $0.taxable }.reduce(0) { $0 + $1.total }
        let taxableLabor = j.items.filter { $0.kind == .labor && $0.taxable }.reduce(0) { $0 + $1.total }
        t.tax = ((taxableParts * shop.partsTax + taxableLabor * shop.laborTax) / 100 * 100).rounded() / 100
        t.total = ((t.subtotal - t.discount + t.tax) * 100).rounded() / 100
        t.paid = j.payments.reduce(0) { $0 + $1.amount }
        return t
    }

    func money(_ v: Double) -> String { v.formatted(.currency(code: shop.currency)) }

    var unpaid: Double { jobs.filter { $0.status == .invoiced }.reduce(0) { $0 + totals($1).balance } }
    var openCount: Int { jobs.filter { [.estimate, .approved, .inProgress].contains($0.status) }.count }
    func revenue(inMonthOf d: Date) -> Double {
        let cal = Calendar.current
        return jobs.flatMap(\.payments).filter { cal.isDate($0.date, equalTo: d, toGranularity: .month) }.reduce(0) { $0 + $1.amount }
    }

    // MARK: presets
    static func defaultPresets(rate: Double) -> [Preset] {
        func area(_ t: String, _ sq: Double, _ p: Double) -> LineItem { LineItem(kind: .labor, title: t, quantity: sq, unitPrice: p) }
        func mat(_ t: String, _ q: Double, _ p: Double) -> LineItem { LineItem(kind: .part, title: t, quantity: q, unitPrice: p) }
        return [
            Preset(title: L("Driveway (2-car)"), items: [area(L("Driveway surface cleaning"), 600, 0.20)]),
            Preset(title: L("House wash (soft wash)"), items: [area(L("House siding soft wash"), 2000, 0.18), mat(L("Soft wash solution"), 1, 25)]),
            Preset(title: L("Deck wash & brighten"), items: [area(L("Deck cleaning"), 300, 0.45), mat(L("Wood brightener"), 1, 18)]),
            Preset(title: L("Roof soft wash"), items: [area(L("Roof soft wash"), 1800, 0.30), mat(L("Roof cleaning solution"), 1, 40)]),
            Preset(title: L("Patio & walkway"), items: [area(L("Patio cleaning"), 250, 0.25), area(L("Walkway cleaning"), 120, 0.25)]),
            Preset(title: L("Fence (per side)"), items: [area(L("Fence cleaning"), 400, 0.25)]),
            Preset(title: L("Gutter brightening"), items: [LineItem(kind: .labor, title: L("Gutter face brightening (linear ft)"), quantity: 150, unitPrice: 1.0)]),
        ]
    }

    // MARK: demo
    func loadDemo() {
        loading = true
        shop = ShopProfile(name: "Brightside Pressure Washing", address: "Springfield & surrounding areas", phone: "(555) 014-7780", email: "hello@brightside.example", license: "Insured · LLC 44821", laborRate: 0.20, partsTax: 7, laborTax: 0, suppliesPercent: 0, suppliesCap: 0, prefix: "PW-", nextNumber: 2109, currency: "USD")
        let c1 = Customer(name: "Linda Moore", phone: "(555) 019-2214", email: "linda.m@example.com", address: "14 Birch Lane")
        let c2 = Customer(name: "Oakview HOA", phone: "(555) 012-9020", email: "board@oakview.example")
        let c3 = Customer(name: "Daniel Kim", phone: "(555) 017-3381")
        let c4 = Customer(name: "Rosa's Café", phone: "(555) 016-0042")
        customers = [c1, c2, c3, c4].sorted { $0.name < $1.name }
        let v1 = Vehicle(customerID: c1.id, year: "2,400", make: "14 Birch Lane", model: "Two-story house", plate: "Springfield")
        let v2 = Vehicle(customerID: c2.id, year: "", make: "Oakview clubhouse & sidewalks", model: "Commercial", plate: "Springfield")
        let v3 = Vehicle(customerID: c3.id, year: "1,800", make: "88 Lake Drive", model: "Ranch house", plate: "Riverton")
        let v4 = Vehicle(customerID: c4.id, year: "", make: "301 Main Street", model: "Storefront", plate: "Springfield")
        vehicles = [v1, v2, v3, v4]
        var j1 = Job(number: 2108, created: Date().addingTimeInterval(-3600 * 4), customerID: c1.id, vehicleID: v1.id, mileageIn: "3,250",
                     complaint: "House wash, driveway and back deck before family party.", notes: "Mildew on north side. Oil stain at garage.", recommendations: "Seal deck next spring. Roof shows algae streaks.", status: .approved)
        j1.items = [LineItem(kind: .labor, title: "House siding soft wash", quantity: 2400, unitPrice: 0.18),
                    LineItem(kind: .labor, title: "Driveway surface cleaning", quantity: 620, unitPrice: 0.20),
                    LineItem(kind: .labor, title: "Deck cleaning", quantity: 230, unitPrice: 0.45),
                    LineItem(kind: .part, title: "Soft wash solution", quantity: 1, unitPrice: 25),
                    LineItem(kind: .fee, title: "Oil stain treatment", quantity: 1, unitPrice: 35, taxable: false)]
        var j2 = Job(number: 2107, created: Date().addingTimeInterval(-86400), customerID: c2.id, vehicleID: v2.id, mileageIn: "5,800", complaint: "Sidewalks and clubhouse patio.", status: .invoiced)
        j2.items = [LineItem(kind: .labor, title: "Sidewalk surface cleaning", quantity: 5200, unitPrice: 0.12), LineItem(kind: .labor, title: "Patio cleaning", quantity: 600, unitPrice: 0.25), LineItem(kind: .fee, title: "Gum removal", quantity: 1, unitPrice: 60, taxable: false)]
        var j3 = Job(number: 2106, created: Date().addingTimeInterval(-86400 * 3), customerID: c3.id, vehicleID: v3.id, mileageIn: "1,800", complaint: "Roof soft wash.", status: .paid)
        j3.items = [LineItem(kind: .labor, title: "Roof soft wash", quantity: 1800, unitPrice: 0.30), LineItem(kind: .part, title: "Roof cleaning solution", quantity: 1, unitPrice: 40)]
        var j4 = Job(number: 2105, created: Date().addingTimeInterval(-86400 * 4), customerID: c4.id, vehicleID: v4.id, complaint: "Storefront sidewalk, monthly.", status: .estimate)
        j4.items = [LineItem(kind: .labor, title: "Sidewalk surface cleaning", quantity: 900, unitPrice: 0.15), LineItem(kind: .labor, title: "Dumpster pad degreasing", quantity: 120, unitPrice: 0.60)]
        jobs = [j1, j2, j3, j4]
        let t3 = totals(j3); jobs[2].payments = [Payment(date: Date().addingTimeInterval(-86400 * 3), amount: t3.total, method: "Card")]
        jobs[1].payments = [Payment(date: Date().addingTimeInterval(-86400), amount: 300, method: "Check")]
        presets = Self.defaultPresets(rate: 0.20)
        loading = false
    }

}
