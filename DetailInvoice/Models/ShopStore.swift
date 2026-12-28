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
    var title: LocalizedStringKey { switch self { case .labor: "Service"; case .part: "Add-on"; case .fee: "Fee" } }
    var icon: String { switch self { case .labor: "sparkles"; case .part: "plus.circle.fill"; case .fee: "doc.text.fill" } }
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
    var before: [Data] = []
    var after: [Data] = []
}

struct ShopProfile: Codable, Hashable {
    var name = ""
    var address = ""
    var phone = ""
    var email = ""
    var license = ""
    var laborRate: Double = 150
    var partsTax: Double = 8.0      // %
    var laborTax: Double = 0        // %
    var suppliesPercent: Double = 0 // % of labor
    var suppliesCap: Double = 35
    var prefix = "GL-"
    var nextNumber = 1001
    var currency = Locale.current.currency?.identifier ?? "USD"
    var terms = "Payment due on completion. Deposits are non-refundable within 24 hours of the appointment. We note pre-existing scratches, dents and stains before starting."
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
        customers = []; vehicles = []; jobs = []; shop = ShopProfile(); presets = Self.defaultPresets(rate: 150)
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
        func svc(_ t: String, _ p: Double) -> LineItem { LineItem(kind: .labor, title: t, quantity: 1, unitPrice: p) }
        func add(_ t: String, _ p: Double) -> LineItem { LineItem(kind: .part, title: t, quantity: 1, unitPrice: p) }
        return [
            Preset(title: L("Exterior wash & wax"), items: [svc(L("Hand wash, dry & spray wax"), 75)]),
            Preset(title: L("Interior deep clean"), items: [svc(L("Vacuum, shampoo, steam & wipe-down"), 150)]),
            Preset(title: L("Full detail"), items: [svc(L("Full detail: interior & exterior"), 225)]),
            Preset(title: L("Paint correction (1-step)"), items: [svc(L("Machine polish, 1-step correction"), 350)]),
            Preset(title: L("Ceramic coating"), items: [svc(L("Paint decontamination & prep"), 150), add(L("Ceramic coating, 2-year"), 450)]),
            Preset(title: L("Add-ons"), items: [add(L("Pet hair removal"), 45), add(L("Engine bay clean"), 40), add(L("Headlight restoration"), 60)]),
            Preset(title: L("SUV / truck upcharge"), items: [LineItem(kind: .fee, title: L("Large vehicle upcharge"), quantity: 1, unitPrice: 40, taxable: false)]),
        ]
    }

    // MARK: demo
    func loadDemo() {
        loading = true
        shop = ShopProfile(name: "Gloss Lab Mobile Detailing", address: "We come to you · Springfield", phone: "(555) 014-6612", email: "book@glosslab.example", license: "Insured", laborRate: 150, partsTax: 7, laborTax: 0, suppliesPercent: 0, suppliesCap: 0, prefix: "GL-", nextNumber: 318, currency: "USD")
        let c1 = Customer(name: "Ashley Turner", phone: "(555) 019-8810", email: "ashley.t@example.com", address: "9 Pine Court")
        let c2 = Customer(name: "Marcus Reed", phone: "(555) 012-4490")
        let c3 = Customer(name: "Elena Petrova", phone: "(555) 017-2203")
        let c4 = Customer(name: "Northside Realty", phone: "(555) 016-7741")
        customers = [c1, c2, c3, c4].sorted { $0.name < $1.name }
        let v1 = Vehicle(customerID: c1.id, year: "2020", make: "Tesla", model: "Model Y", plate: "EVY2020", color: "Pearl white")
        let v2 = Vehicle(customerID: c2.id, year: "2018", make: "Chevrolet", model: "Silverado", plate: "MRC881", color: "Black")
        let v3 = Vehicle(customerID: c3.id, year: "2022", make: "Mazda", model: "CX-5", color: "Soul red")
        let v4 = Vehicle(customerID: c4.id, year: "2021", make: "Ford", model: "Explorer", color: "Grey")
        vehicles = [v1, v2, v3, v4]
        var j1 = Job(number: 317, created: Date().addingTimeInterval(-3600 * 2), customerID: c1.id, vehicleID: v1.id, mileageIn: "34,120",
                     complaint: "Full detail and ceramic coating before road trip.", notes: "Light swirls on hood, coffee stain on passenger seat.", recommendations: "Maintenance wash every 4 weeks keeps the coating at its best.", status: .inProgress)
        j1.items = [LineItem(kind: .labor, title: "Full detail: interior & exterior", quantity: 1, unitPrice: 225),
                    LineItem(kind: .labor, title: "Paint decontamination & prep", quantity: 1, unitPrice: 150),
                    LineItem(kind: .part, title: "Ceramic coating, 2-year", quantity: 1, unitPrice: 450),
                    LineItem(kind: .part, title: "Stain extraction", quantity: 1, unitPrice: 35)]
        j1.payments = [Payment(date: Date().addingTimeInterval(-3600 * 30), amount: 200, method: "Card")]
        var j2 = Job(number: 316, created: Date().addingTimeInterval(-86400), customerID: c2.id, vehicleID: v2.id, complaint: "Interior deep clean, dog hair.", status: .invoiced)
        j2.items = [LineItem(kind: .labor, title: "Vacuum, shampoo, steam & wipe-down", quantity: 1, unitPrice: 150), LineItem(kind: .part, title: "Pet hair removal", quantity: 1, unitPrice: 45), LineItem(kind: .fee, title: "Large vehicle upcharge", quantity: 1, unitPrice: 40, taxable: false)]
        var j3 = Job(number: 315, created: Date().addingTimeInterval(-86400 * 2), customerID: c3.id, vehicleID: v3.id, complaint: "Exterior wash & wax.", status: .paid)
        j3.items = [LineItem(kind: .labor, title: "Hand wash, dry & spray wax", quantity: 1, unitPrice: 75), LineItem(kind: .part, title: "Headlight restoration", quantity: 1, unitPrice: 60)]
        var j4 = Job(number: 314, created: Date().addingTimeInterval(-86400 * 3), customerID: c4.id, vehicleID: v4.id, complaint: "Fleet: 3 SUVs, monthly.", status: .estimate)
        j4.items = [LineItem(kind: .labor, title: "Full detail: interior & exterior", quantity: 3, unitPrice: 199)]
        j1.before = Self.demoPhoto(dirty: true); j1.after = Self.demoPhoto(dirty: false)
        jobs = [j1, j2, j3, j4]
        let t3 = totals(j3); jobs[2].payments = [Payment(date: Date().addingTimeInterval(-86400 * 2), amount: t3.total, method: "Card")]
        presets = Self.defaultPresets(rate: 150)
        loading = false
    }

    /// Simple generated paint-panel photos for demo / screenshots.
    static func demoPhoto(dirty: Bool) -> [Data] {
        let r = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 450))
        let img = r.image { c in
            let g = CGGradient(colorsSpace: nil, colors: [UIColor(red: 0.55, green: 0.05, blue: 0.08, alpha: 1).cgColor, UIColor(red: 0.85, green: 0.12, blue: 0.15, alpha: 1).cgColor, UIColor(red: 0.35, green: 0.02, blue: 0.05, alpha: 1).cgColor] as CFArray, locations: [0, 0.5, 1])!
            c.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 600, y: 450), options: [])
            if dirty {
                UIColor(red: 0.55, green: 0.5, blue: 0.42, alpha: 0.35).setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 600, height: 450))
                for i in 0..<220 { let x = CGFloat((i * 137) % 600), y = CGFloat((i * 89) % 450); UIColor(red: 0.35, green: 0.3, blue: 0.25, alpha: 0.45).setFill(); UIBezierPath(ovalIn: CGRect(x: x, y: y, width: CGFloat(4 + i % 9), height: CGFloat(4 + i % 7))).fill() }
            } else {
                UIColor(white: 1, alpha: 0.55).setFill(); UIBezierPath(roundedRect: CGRect(x: 80, y: 60, width: 440, height: 40), cornerRadius: 20).fill()
                UIColor(white: 1, alpha: 0.25).setFill(); UIBezierPath(roundedRect: CGRect(x: 140, y: 120, width: 300, height: 18), cornerRadius: 9).fill()
            }
        }
        return [img.jpegData(compressionQuality: 0.8)!]
    }

}
