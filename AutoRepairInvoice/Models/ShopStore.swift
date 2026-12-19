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
    var title: String { [year, make, model].filter { !$0.isEmpty }.joined(separator: " ").ifEmpty(L("Vehicle")) }
}

enum LineKind: String, Codable, CaseIterable, Identifiable {
    case labor, part, fee
    var id: String { rawValue }
    var title: LocalizedStringKey { switch self { case .labor: "Labor"; case .part: "Part"; case .fee: "Fee" } }
    var icon: String { switch self { case .labor: "wrench.and.screwdriver.fill"; case .part: "gearshape.2.fill"; case .fee: "doc.text.fill" } }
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
    var laborRate: Double = 120
    var partsTax: Double = 8.0      // %
    var laborTax: Double = 0        // %
    var suppliesPercent: Double = 5 // % of labor
    var suppliesCap: Double = 35
    var prefix = "RO-"
    var nextNumber = 1001
    var currency = Locale.current.currency?.identifier ?? "USD"
    var terms = "Payment due on completion. All parts and labor are warranted for 12 months or 12,000 miles, whichever comes first."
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
        customers = []; vehicles = []; jobs = []; shop = ShopProfile(); presets = Self.defaultPresets(rate: 120)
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
        func lab(_ t: String, _ h: Double) -> LineItem { LineItem(kind: .labor, title: t, quantity: h, unitPrice: rate) }
        func part(_ t: String, _ q: Double, _ p: Double, _ n: String = "") -> LineItem { LineItem(kind: .part, title: t, partNumber: n, quantity: q, unitPrice: p) }
        return [
            Preset(title: L("Oil & filter change"), items: [lab(L("Oil & filter change"), 0.5), part(L("Synthetic oil (qt)"), 5, 9.5), part(L("Oil filter"), 1, 12)]),
            Preset(title: L("Front brake pads & rotors"), items: [lab(L("Replace front pads & rotors"), 1.8), part(L("Brake pad set"), 1, 68), part(L("Brake rotor"), 2, 74)]),
            Preset(title: L("Battery replacement"), items: [lab(L("Test & replace battery"), 0.4), part(L("Battery"), 1, 189)]),
            Preset(title: L("Diagnostic"), items: [lab(L("Check engine light diagnosis"), 1)]),
            Preset(title: L("Tire rotation & balance"), items: [lab(L("Rotate & balance 4 tires"), 0.8)]),
            Preset(title: L("A/C recharge"), items: [lab(L("A/C evacuate & recharge"), 1), part(L("Refrigerant (lb)"), 2, 35)]),
        ]
    }

    // MARK: demo
    func loadDemo() {
        loading = true
        shop = ShopProfile(name: "Lakeside Auto Repair", address: "418 Mill Road, Springfield", phone: "(555) 014-2290", email: "service@lakesideauto.example", license: "ARD 228913", laborRate: 135, partsTax: 8.25, laborTax: 0, suppliesPercent: 5, suppliesCap: 35, prefix: "RO-", nextNumber: 1049, currency: "USD")
        let c1 = Customer(name: "Maria Gonzalez", phone: "(555) 019-4471", email: "maria.g@example.com", address: "22 Oak Street")
        let c2 = Customer(name: "James Carter", phone: "(555) 012-8830", email: "jcarter@example.com")
        let c3 = Customer(name: "Priya Shah", phone: "(555) 017-5502")
        let c4 = Customer(name: "Tom Becker", phone: "(555) 016-3349")
        customers = [c3, c1, c2, c4].sorted { $0.name < $1.name }
        let v1 = Vehicle(customerID: c1.id, year: "2019", make: "Toyota", model: "Camry SE", vin: "4T1B11HK3KU712045", plate: "7KTR219", color: "Silver")
        let v2 = Vehicle(customerID: c2.id, year: "2016", make: "Ford", model: "F-150 XLT", vin: "1FTEW1EF8GFA33918", plate: "TRK4410", color: "Blue")
        let v3 = Vehicle(customerID: c3.id, year: "2021", make: "Honda", model: "CR-V EX", vin: "2HKRW2H85MH604217", plate: "8HSN552")
        let v4 = Vehicle(customerID: c4.id, year: "2014", make: "Subaru", model: "Outback", plate: "4BKR901")
        vehicles = [v1, v2, v3, v4]
        let r = 135.0
        var j1 = Job(number: 1048, created: Date().addingTimeInterval(-3600 * 3), customerID: c1.id, vehicleID: v1.id, mileageIn: "68,412",
                     complaint: "Grinding noise when braking, front end.", notes: "Front pads at 2 mm, rotors scored.",
                     recommendations: "Rear brakes at 5 mm, recheck at next oil change. Cabin filter dirty.", status: .inProgress)
        j1.items = [LineItem(kind: .labor, title: "Replace front pads & rotors", quantity: 1.8, unitPrice: r),
                    LineItem(kind: .part, title: "Ceramic brake pad set", partNumber: "D1293", quantity: 1, unitPrice: 68.4),
                    LineItem(kind: .part, title: "Front brake rotor", partNumber: "BR901487", quantity: 2, unitPrice: 74.9),
                    LineItem(kind: .labor, title: "Brake fluid flush", quantity: 0.6, unitPrice: r),
                    LineItem(kind: .part, title: "DOT 3 brake fluid", quantity: 1, unitPrice: 14.5),
                    LineItem(kind: .fee, title: "Hazardous waste disposal", quantity: 1, unitPrice: 6, taxable: false)]
        j1.payments = [Payment(date: Date().addingTimeInterval(-3600 * 3), amount: 150, method: "Card")]
        var j2 = Job(number: 1047, created: Date().addingTimeInterval(-86400), customerID: c2.id, vehicleID: v2.id, mileageIn: "112,960",
                     complaint: "Check engine light on, rough idle.", status: .invoiced)
        j2.items = [LineItem(kind: .labor, title: "Check engine light diagnosis", quantity: 1, unitPrice: r),
                    LineItem(kind: .labor, title: "Replace ignition coil cyl. 4", quantity: 0.7, unitPrice: r),
                    LineItem(kind: .part, title: "Ignition coil", partNumber: "DG-511", quantity: 1, unitPrice: 89),
                    LineItem(kind: .part, title: "Spark plug", partNumber: "SP-546", quantity: 6, unitPrice: 11.5)]
        var j3 = Job(number: 1046, created: Date().addingTimeInterval(-86400 * 2), customerID: c3.id, vehicleID: v3.id, mileageIn: "31,208", complaint: "Oil change and tire rotation.", status: .paid)
        j3.items = [LineItem(kind: .labor, title: "Oil & filter change", quantity: 0.5, unitPrice: r), LineItem(kind: .part, title: "0W-20 synthetic oil (qt)", quantity: 4.5, unitPrice: 9.5),
                    LineItem(kind: .part, title: "Oil filter", quantity: 1, unitPrice: 12), LineItem(kind: .labor, title: "Rotate & balance 4 tires", quantity: 0.8, unitPrice: r)]
        j3.payments = [Payment(date: Date().addingTimeInterval(-86400 * 2), amount: 0, method: "Card")]
        var j4 = Job(number: 1045, created: Date().addingTimeInterval(-86400 * 3), customerID: c4.id, vehicleID: v4.id, mileageIn: "143,077", complaint: "A/C blowing warm.", status: .estimate)
        j4.items = [LineItem(kind: .labor, title: "A/C performance check", quantity: 0.8, unitPrice: r), LineItem(kind: .labor, title: "Replace A/C compressor", quantity: 3.2, unitPrice: r),
                    LineItem(kind: .part, title: "A/C compressor & clutch", quantity: 1, unitPrice: 412), LineItem(kind: .part, title: "Refrigerant (lb)", quantity: 2, unitPrice: 35)]
        jobs = [j1, j2, j3, j4]
        let t3 = totals(j3); jobs[2].payments = [Payment(date: Date().addingTimeInterval(-86400 * 2), amount: t3.total, method: "Card")]
        presets = Self.defaultPresets(rate: r)
        loading = false
    }
}
