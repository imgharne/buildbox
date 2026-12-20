import SwiftUI

enum Nutrient: String, CaseIterable, Identifiable, Codable {
    case potassium, sodium, phosphorus, protein, fluid
    var id: String { rawValue }
    var titleKey: String { ["potassium": "Potassium", "sodium": "Sodium", "phosphorus": "Phosphorus", "protein": "Protein", "fluid": "Fluid"][rawValue]! }
    var title: String { L(titleKey) }
    var symbol: String { ["potassium": "K", "sodium": "Na", "phosphorus": "P", "protein": "Pro", "fluid": "H₂O"][rawValue]! }
    var unit: String { switch self { case .protein: return "g"; case .fluid: return "ml"; default: return "mg" } }
    var color: Color {
        switch self {
        case .potassium: return Color(red: 0.49, green: 0.33, blue: 0.78)
        case .sodium: return Color(red: 0.20, green: 0.45, blue: 0.80)
        case .phosphorus: return Color(red: 0.90, green: 0.52, blue: 0.16)
        case .protein: return Color(red: 0.22, green: 0.60, blue: 0.42)
        case .fluid: return Color(red: 0.13, green: 0.66, blue: 0.75)
        }
    }
    /// Per-serving levels commonly used in renal diet teaching (low / medium / high).
    var thresholds: (Double, Double)? {
        switch self {
        case .potassium: return (150, 250)
        case .sodium: return (140, 400)
        case .phosphorus: return (100, 200)
        default: return nil
        }
    }
}

enum Level { case low, medium, high
    var color: Color { switch self { case .low: return Theme.good; case .medium: return Theme.warn; case .high: return Theme.bad } }
    var titleKey: String { switch self { case .low: return "Low"; case .medium: return "Medium"; case .high: return "High" } }
}

enum FoodCategory: String, Codable, CaseIterable, Identifiable {
    case fruit, veg, grain, protein, dairy, drink, snack, mixed, condiment, custom
    var id: String { rawValue }
    var titleKey: String { ["fruit": "Fruit", "veg": "Vegetables", "grain": "Grains", "protein": "Protein foods", "dairy": "Dairy", "drink": "Drinks", "snack": "Snacks", "mixed": "Meals", "condiment": "Condiments", "custom": "My foods"][rawValue]! }
    var icon: String { ["fruit": "apple.logo", "veg": "carrot.fill", "grain": "takeoutbag.and.cup.and.straw.fill", "protein": "fish.fill", "dairy": "cup.and.saucer.fill", "drink": "waterbottle.fill", "snack": "birthday.cake.fill", "mixed": "fork.knife", "condiment": "saltshaker.fill", "custom": "star.fill"][rawValue]! }
}

struct Food: Codable, Identifiable, Hashable {
    var id: String
    var category: FoodCategory
    var name: String
    var serving: String
    var grams: Double
    var potassium: Double
    var sodium: Double
    var phosphorus: Double
    var protein: Double
    var fluid: Double
    var displayName: String { category == .custom ? name : L(name) }
    var displayServing: String { category == .custom ? serving : L(serving) }
    func value(_ n: Nutrient) -> Double {
        switch n { case .potassium: return potassium; case .sodium: return sodium; case .phosphorus: return phosphorus; case .protein: return protein; case .fluid: return fluid }
    }
    func level(_ n: Nutrient) -> Level? {
        guard let (lo, hi) = n.thresholds else { return nil }
        let v = value(n); return v < lo ? .low : (v <= hi ? .medium : .high)
    }
}

enum Meal: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack
    var id: String { rawValue }
    var titleKey: String { ["breakfast": "Breakfast", "lunch": "Lunch", "dinner": "Dinner", "snack": "Snacks"][rawValue]! }
    static var now: Meal { let h = Calendar.current.component(.hour, from: Date()); return h < 11 ? .breakfast : h < 15 ? .lunch : h < 21 ? .dinner : .snack }
}

struct LogEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var meal: Meal = .now
    var food: Food
    var servings: Double = 1
    func value(_ n: Nutrient) -> Double { food.value(n) * servings }
}

enum Plan: String, Codable, CaseIterable, Identifiable {
    case ckd34, ckd5, hemo, pd, custom
    var id: String { rawValue }
    var titleKey: String { ["ckd34": "CKD stage 3–4 (not on dialysis)", "ckd5": "CKD stage 5 (not on dialysis)", "hemo": "Hemodialysis", "pd": "Peritoneal dialysis", "custom": "My dietitian's numbers"][rawValue]! }
    var limits: [Nutrient: Double] {
        switch self {
        case .ckd34: return [.potassium: 2500, .sodium: 2000, .phosphorus: 900, .protein: 50, .fluid: 2000]
        case .ckd5:  return [.potassium: 2000, .sodium: 2000, .phosphorus: 800, .protein: 45, .fluid: 1500]
        case .hemo:  return [.potassium: 2000, .sodium: 2000, .phosphorus: 1000, .protein: 80, .fluid: 1000]
        case .pd:    return [.potassium: 3000, .sodium: 2000, .phosphorus: 1000, .protein: 85, .fluid: 1500]
        case .custom: return Plan.ckd34.limits
        }
    }
}

struct KidneyData: Codable {
    var plan: Plan = .ckd34
    var limits: [String: Double] = Dictionary(uniqueKeysWithValues: Plan.ckd34.limits.map { ($0.key.rawValue, $0.value) })
    var log: [LogEntry] = []
    var myFoods: [Food] = []
    var favorites: [String] = []
}

@MainActor
final class KidneyStore: ObservableObject {
    static let shared = KidneyStore()
    @Published var data = KidneyData() { didSet { save() } }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("kidney.json")
    private let cal = Calendar.current

    init() { if let d = try? Data(contentsOf: url), let v = try? JSONDecoder().decode(KidneyData.self, from: d) { data = v } }
    private func save() { try? JSONEncoder().encode(data).write(to: url, options: [.atomic, .completeFileProtection]) }

    var foods: [Food] { data.myFoods + FoodDB.all }
    func limit(_ n: Nutrient) -> Double { data.limits[n.rawValue] ?? Plan.ckd34.limits[n]! }
    func setPlan(_ p: Plan) {
        data.plan = p
        if p != .custom { data.limits = Dictionary(uniqueKeysWithValues: p.limits.map { ($0.key.rawValue, $0.value) }) }
    }

    func entries(on day: Date) -> [LogEntry] { data.log.filter { cal.isDate($0.date, inSameDayAs: day) } }
    func total(_ n: Nutrient, on day: Date) -> Double { entries(on: day).reduce(0) { $0 + $1.value(n) } }
    func add(_ f: Food, servings: Double = 1, meal: Meal = .now, date: Date = Date()) { data.log.append(LogEntry(date: date, meal: meal, food: f, servings: servings)) }
    func isFavorite(_ f: Food) -> Bool { data.favorites.contains(f.id) }
    func toggleFavorite(_ f: Food) { if isFavorite(f) { data.favorites.removeAll { $0 == f.id } } else { data.favorites.append(f.id) } }

    /// Foods logged most often, for quick re-adding.
    var recent: [Food] {
        var seen = Set<String>(); var out: [Food] = []
        for e in data.log.sorted(by: { $0.date > $1.date }) where !seen.contains(e.food.id) { seen.insert(e.food.id); out.append(e.food); if out.count == 8 { break } }
        return out
    }

    func deleteAll() { data = KidneyData(); try? FileManager.default.removeItem(at: url) }

    func loadDemo() {
        var x = KidneyData(); x.plan = .hemo; x.limits = Dictionary(uniqueKeysWithValues: Plan.hemo.limits.map { ($0.key.rawValue, $0.value) })
        let f = { (n: String) in FoodDB.all.first { $0.name == n }! }
        let today = cal.startOfDay(for: Date())
        func at(_ d: Int, _ h: Int) -> Date { cal.date(bySettingHour: h, minute: 10, second: 0, of: cal.date(byAdding: .day, value: d, to: today)!)! }
        let plan: [(Int, Int, Meal, String, Double)] = [
            (0, 8, .breakfast, "Egg, large", 2), (0, 8, .breakfast, "White bread", 2), (0, 8, .breakfast, "Blueberries", 1), (0, 8, .breakfast, "Coffee, brewed", 1),
            (0, 12, .lunch, "Chicken breast, cooked", 1), (0, 12, .lunch, "White rice, cooked", 2), (0, 12, .lunch, "Green beans, cooked", 1), (0, 12, .lunch, "Water", 1),
            (0, 15, .snack, "Apple, medium", 1),
        ]
        var log: [LogEntry] = plan.map { LogEntry(date: at($0.0, $0.1), meal: $0.2, food: f($0.3), servings: $0.4) }
        let days: [[(Meal, String, Double)]] = [
            [(.breakfast, "Oatmeal, cooked", 1), (.lunch, "Tuna salad sandwich", 1), (.dinner, "Salmon, cooked", 1), (.dinner, "Pasta, cooked", 2), (.dinner, "Water", 2)],
            [(.breakfast, "Cornflakes", 1), (.breakfast, "Rice milk, unenriched", 1), (.lunch, "Pizza, cheese", 2), (.dinner, "Turkey, roasted", 1), (.dinner, "Cauliflower, cooked", 1), (.snack, "Water", 2)],
            [(.breakfast, "Pancake, plain", 2), (.lunch, "Chicken noodle soup", 1), (.dinner, "Beef, lean, cooked", 1), (.dinner, "Potato, baked with skin", 1), (.snack, "Water", 1)],
            [(.breakfast, "Bagel, plain", 1), (.breakfast, "Cream cheese", 1), (.lunch, "Egg whites", 1), (.dinner, "Shrimp, cooked", 1), (.dinner, "White rice, cooked", 2), (.snack, "Water", 2)],
            [(.breakfast, "Egg, large", 2), (.lunch, "Hamburger with bun", 1), (.dinner, "Tilapia, cooked", 1), (.dinner, "Couscous, cooked", 2), (.snack, "Water", 2)],
            [(.breakfast, "Oatmeal, cooked", 1), (.lunch, "Chicken breast, cooked", 1), (.dinner, "Spaghetti with meat sauce", 1), (.snack, "Banana, medium", 1)],
        ]
        for (i, d) in days.enumerated() { for (m, n, s) in d { log.append(LogEntry(date: at(-(i + 1), m == .breakfast ? 8 : m == .lunch ? 12 : m == .dinner ? 19 : 16), meal: m, food: f(n), servings: s)) } }
        x.log = log
        x.favorites = [f("White rice, cooked").id, f("Chicken breast, cooked").id, f("Apple, medium").id]
        data = x
    }
}
