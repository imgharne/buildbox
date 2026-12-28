import SwiftUI

enum Unit: String, Codable, CaseIterable, Identifiable {
    case g, kg, oz, lb, ml, l, flOz, cup, tsp, tbsp, each
    var id: String { rawValue }
    var label: String { ["g": "g", "kg": "kg", "oz": "oz", "lb": "lb", "ml": "ml", "l": "L", "flOz": "fl oz", "cup": "cup", "tsp": "tsp", "tbsp": "tbsp", "each": L("each")][rawValue]! }
    /// Factor to the base unit of its family (g, ml or each).
    var factor: Double { ["g": 1, "kg": 1000, "oz": 28.3495, "lb": 453.592, "ml": 1, "l": 1000, "flOz": 29.5735, "cup": 236.588, "tsp": 4.92892, "tbsp": 14.7868, "each": 1][rawValue]! }
    var family: Int { switch self { case .g, .kg, .oz, .lb: return 0; case .ml, .l, .flOz, .cup, .tsp, .tbsp: return 1; case .each: return 2 } }
    var compatible: [Unit] { Unit.allCases.filter { $0.family == family } }
}

struct Material: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var category = ""
    var packPrice: Double = 0
    var packSize: Double = 1
    var unit: Unit = .g
    /// Cost of one base unit (g, ml or each).
    var costPerBase: Double { packSize > 0 ? packPrice / (packSize * unit.factor) : 0 }
    func cost(_ amount: Double, _ u: Unit) -> Double { u.family == unit.family ? costPerBase * amount * u.factor : 0 }
}

struct Usage: Codable, Identifiable, Hashable {
    var id = UUID()
    var materialID: UUID
    var amount: Double = 0
    var unit: Unit = .g
}

struct Extra: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var amount: Double = 0
    var perUnit = false
}

/// Machine time, used by the 3D printing app (hidden elsewhere).
struct Machine: Codable, Hashable {
    var hours: Double = 0
    var watts: Double = 0
    var kwhPrice: Double = 0
    var wearPerHour: Double = 0
    var failurePercent: Double = 0
}

struct Product: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var created = Date()
    var yield: Double = 1
    var usages: [Usage] = []
    var laborMinutes: Double = 0
    var extras: [Extra] = []
    var machine = Machine()
    var markup: Double? = nil      // % profit; nil = use default
    var notes = ""
    var photo: Data?
    var favorite = false
}

struct Breakdown {
    var materials: Double = 0, labor: Double = 0, extras: Double = 0, machine: Double = 0, overhead: Double = 0
    var total: Double { materials + labor + extras + machine + overhead }
    var perUnit: Double = 0
    var price: Double = 0          // suggested price per unit
    var profit: Double { price - perUnit }
    var wholesale: Double = 0
}

struct CostSettings: Codable {
    var hourlyRate: Double = 20
    var overheadPercent: Double = 10
    var markup: Double = 30
    var wholesaleFactor: Double = 2
    var retailFactor: Double = 2
    var currency = Locale.current.currency?.identifier ?? "USD"
    var kwhPrice: Double = 0.16
    var watts: Double = 120
    var wearPerHour: Double = 0.25
    var failurePercent: Double = 5
}

struct CostData: Codable {
    var materials: [Material] = []
    var products: [Product] = []
    var settings = CostSettings()
    var categoryOrder: [String] = []
}

@MainActor
final class CostStore: ObservableObject {
    static let shared = CostStore()
    @Published var data = CostData() { didSet { save() } }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("cost.json")

    init() {
        if let d = try? Data(contentsOf: url), let v = try? JSONDecoder().decode(CostData.self, from: d) { data = v }
        else { data = AppKind.starter() }
    }
    private func save() { try? JSONEncoder().encode(data).write(to: url, options: .atomic) }

    func material(_ id: UUID) -> Material? { data.materials.first { $0.id == id } }
    func money(_ v: Double) -> String { v.formatted(.currency(code: data.settings.currency).precision(.fractionLength(2))) }

    func breakdown(_ p: Product) -> Breakdown {
        let s = data.settings
        var b = Breakdown()
        b.materials = p.usages.reduce(0) { acc, u in acc + (material(u.materialID)?.cost(u.amount, u.unit) ?? 0) }
        b.labor = p.laborMinutes / 60 * s.hourlyRate
        let y = max(p.yield, 1)
        b.extras = p.extras.reduce(0) { $0 + ($1.perUnit ? $1.amount * y : $1.amount) }
        if AppKind.usesMachine {
            let m = p.machine
            let energy = m.hours * m.watts / 1000 * m.kwhPrice
            b.machine = energy + m.hours * m.wearPerHour
            let fail = min(m.failurePercent, 90) / 100
            if fail > 0 { b.materials /= (1 - fail); b.machine /= (1 - fail) }
        }
        b.overhead = (b.materials + b.extras + b.machine) * s.overheadPercent / 100
        b.perUnit = b.total / y
        let mk = p.markup ?? s.markup
        b.price = (b.perUnit * (1 + mk / 100) * 100).rounded() / 100
        b.wholesale = b.price
        return b
    }

    func upsert(_ m: Material) { if let i = data.materials.firstIndex(where: { $0.id == m.id }) { data.materials[i] = m } else { data.materials.append(m) } }
    func upsert(_ p: Product) { if let i = data.products.firstIndex(where: { $0.id == p.id }) { data.products[i] = p } else { data.products.insert(p, at: 0) } }
    func usedIn(_ m: Material) -> Int { data.products.filter { $0.usages.contains { $0.materialID == m.id } }.count }

    var categories: [String] {
        var seen: [String] = []
        for m in data.materials where !seen.contains(m.category) { seen.append(m.category) }
        return seen
    }

    func deleteAll() { data = AppKind.starter(); try? FileManager.default.removeItem(at: url) }
    func loadDemo() { data = AppKind.demo() }
}
