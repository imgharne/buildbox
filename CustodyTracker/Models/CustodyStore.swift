import SwiftUI

enum Pattern: String, Codable, CaseIterable, Identifiable {
    case alternatingWeeks, twoTwoThree, twoTwoFiveFive, threeFourFourThree, everyOtherWeekend, custom
    var id: String { rawValue }
    var titleKey: String {
        switch self {
        case .alternatingWeeks: return "Alternating weeks (7-7)"
        case .twoTwoThree: return "2-2-3 rotation"
        case .twoTwoFiveFive: return "2-2-5-5 rotation"
        case .threeFourFourThree: return "3-4-4-3 rotation"
        case .everyOtherWeekend: return "Every other weekend"
        case .custom: return "Custom 14-day cycle"
        }
    }
    var title: String { L(titleKey) }
    /// 14-day cycle: 0 = parent A (you), 1 = parent B.
    func cycle(custom: [Int]) -> [Int] {
        switch self {
        case .alternatingWeeks: return [0,0,0,0,0,0,0, 1,1,1,1,1,1,1]
        case .twoTwoThree: return [0,0,1,1,0,0,0, 1,1,0,0,1,1,1]
        case .twoTwoFiveFive: return [0,0,1,1,0,0,0,0,0, 1,1,1,1,1]
        case .threeFourFourThree: return [0,0,0,1,1,1,1, 0,0,0,0,1,1,1]
        case .everyOtherWeekend: return [0,0,0,0,0,1,1, 0,0,0,0,0,0,0]
        case .custom: return custom.count == 14 ? custom : Array(repeating: 0, count: 14)
        }
    }
}

struct Override: Codable, Identifiable, Hashable {
    var id = UUID()
    var day: Date
    var parent: Int
    var note: String = ""
}

enum HandoffStatus: String, Codable, CaseIterable, Identifiable {
    case onTime, late, missed, cancelled
    var id: String { rawValue }
    var titleKey: String { ["onTime": "On time", "late": "Late", "missed": "No-show", "cancelled": "Cancelled"][rawValue]! }
    var title: String { L(titleKey) }
    var color: Color { switch self { case .onTime: return Theme.green; case .late: return Theme.mustard; case .missed: return Theme.red; case .cancelled: return Theme.dim } }
}

struct Handoff: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var toParent = 0
    var location = ""
    var status: HandoffStatus = .onTime
    var minutesLate = 0
    var notes = ""
}

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case medical, school, activities, clothing, childcare, travel, other
    var id: String { rawValue }
    var titleKey: String { ["medical": "Medical", "school": "School", "activities": "Activities", "clothing": "Clothing", "childcare": "Childcare", "travel": "Travel", "other": "Other"][rawValue]! }
    var title: String { L(titleKey) }
    var icon: String { ["medical": "cross.case.fill", "school": "backpack.fill", "activities": "soccerball", "clothing": "tshirt.fill", "childcare": "figure.and.child.holdinghands", "travel": "car.fill", "other": "tag.fill"][rawValue]! }
}

struct Expense: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var title = ""
    var category: ExpenseCategory = .other
    var amount: Double = 0
    var paidBy = 0
    var myShare: Double = 50      // % owed by parent A
    var settled = false
    var note = ""
    /// Amount the other parent owes the payer (positive = owed to the payer).
    var owedToPayer: Double { amount * (paidBy == 0 ? (100 - myShare) : myShare) / 100 }
}

enum JournalTag: String, Codable, CaseIterable, Identifiable {
    case communication, scheduleChange, childNote, incident
    var id: String { rawValue }
    var titleKey: String { ["communication": "Communication", "scheduleChange": "Schedule change", "childNote": "Child note", "incident": "Incident"][rawValue]! }
    var title: String { L(titleKey) }
    var icon: String { ["communication": "bubble.left.and.bubble.right.fill", "scheduleChange": "calendar.badge.clock", "childNote": "heart.text.square.fill", "incident": "exclamationmark.triangle.fill"][rawValue]! }
}

struct JournalEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var tag: JournalTag = .communication
    var text = ""
}

struct Family: Codable {
    var me = "Me"
    var other = "Co-parent"
    var children: [String] = []
    var pattern: Pattern = .alternatingWeeks
    var custom: [Int] = Array(repeating: 0, count: 14)
    var start = Calendar.current.startOfDay(for: Date())
    var handoffTime = "18:00"
    var currency = Locale.current.currency?.identifier ?? "USD"
}

struct CustodyData: Codable {
    var family = Family()
    var overrides: [Override] = []
    var handoffs: [Handoff] = []
    var expenses: [Expense] = []
    var journal: [JournalEntry] = []
}

@MainActor
final class CustodyStore: ObservableObject {
    static let shared = CustodyStore()
    @Published var data = CustodyData() { didSet { save() } }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("custody.json")
    private let cal = Calendar.current

    init() {
        if let d = try? Data(contentsOf: url), let v = try? JSONDecoder().decode(CustodyData.self, from: d) { data = v }
    }
    private func save() { try? JSONEncoder().encode(data).write(to: url, options: [.atomic, .completeFileProtection]) }

    func name(_ p: Int) -> String { p == 0 ? data.family.me : data.family.other }
    func color(_ p: Int) -> Color { p == 0 ? Theme.parentA : Theme.parentB }

    func override(on day: Date) -> Override? { data.overrides.first { cal.isDate($0.day, inSameDayAs: day) } }
    func scheduled(on day: Date) -> Int {
        let c = data.family.pattern.cycle(custom: data.family.custom)
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: data.family.start), to: cal.startOfDay(for: day)).day ?? 0
        return c[((n % 14) + 14) % 14]
    }
    func parent(on day: Date) -> Int { override(on: day)?.parent ?? scheduled(on: day) }

    func setOverride(_ day: Date, parent: Int?, note: String = "") {
        data.overrides.removeAll { cal.isDate($0.day, inSameDayAs: day) }
        if let parent, parent != scheduled(on: day) { data.overrides.append(Override(day: cal.startOfDay(for: day), parent: parent, note: note)) }
    }

    /// Next day the children change homes, and who gets them.
    func nextChange(from day: Date = Date()) -> (Date, Int)? {
        let p = parent(on: day)
        for i in 1...60 { let d = cal.date(byAdding: .day, value: i, to: cal.startOfDay(for: day))!; if parent(on: d) != p { return (d, parent(on: d)) } }
        return nil
    }

    func split(in interval: DateInterval) -> (Int, Int) {
        var a = 0, b = 0, d = cal.startOfDay(for: interval.start)
        while d < interval.end { if parent(on: d) == 0 { a += 1 } else { b += 1 }; d = cal.date(byAdding: .day, value: 1, to: d)! }
        return (a, b)
    }
    var thisYear: DateInterval { cal.dateInterval(of: .year, for: Date())! }

    /// Positive: the co-parent owes me. Negative: I owe the co-parent.
    var balance: Double {
        data.expenses.filter { !$0.settled }.reduce(0) { $0 + ($1.paidBy == 0 ? $1.owedToPayer : -$1.owedToPayer) }
    }
    func money(_ v: Double) -> String { v.formatted(.currency(code: data.family.currency)) }

    func upsert(_ h: Handoff) { if let i = data.handoffs.firstIndex(where: { $0.id == h.id }) { data.handoffs[i] = h } else { data.handoffs.append(h) } }
    func upsert(_ e: Expense) { if let i = data.expenses.firstIndex(where: { $0.id == e.id }) { data.expenses[i] = e } else { data.expenses.append(e) } }
    func upsert(_ j: JournalEntry) { if let i = data.journal.firstIndex(where: { $0.id == j.id }) { data.journal[i] = j } else { data.journal.append(j) } }

    func deleteAll() { data = CustodyData(); try? FileManager.default.removeItem(at: url) }

    func loadDemo() {
        let today = cal.startOfDay(for: Date())
        func d(_ n: Int, _ h: Int = 18, _ m: Int = 0) -> Date { cal.date(bySettingHour: h, minute: m, second: 0, of: cal.date(byAdding: .day, value: n, to: today)!)! }
        var f = Family(); f.me = "Jordan"; f.other = "Alex"; f.children = ["Mia", "Leo"]; f.pattern = .twoTwoThree
        f.start = cal.date(byAdding: .day, value: -((cal.component(.weekday, from: today) + 5) % 7) - 14, to: today)!
        f.currency = "USD"
        var x = CustodyData(); x.family = f
        x.overrides = [Override(day: d(9), parent: 0, note: "Swapped for Alex's work trip")]
        x.handoffs = [
            Handoff(date: d(-1, 18, 5), toParent: 0, location: "Lincoln Elementary", status: .onTime),
            Handoff(date: d(-3, 18, 25), toParent: 1, location: "Alex's apartment", status: .late, minutesLate: 25, notes: "Texted at 6:10 that traffic was heavy."),
            Handoff(date: d(-5, 17, 55), toParent: 0, location: "Lincoln Elementary", status: .onTime),
            Handoff(date: d(-8, 18, 0), toParent: 1, location: "Starbucks, Main St", status: .onTime),
            Handoff(date: d(-10, 18, 0), toParent: 0, location: "Lincoln Elementary", status: .cancelled, notes: "Mia sick, stayed with Alex. Agreed by text."),
        ]
        x.expenses = [
            Expense(date: d(-2), title: "Dentist – Mia cleaning", category: .medical, amount: 140, paidBy: 0),
            Expense(date: d(-6), title: "Soccer season fee – Leo", category: .activities, amount: 220, paidBy: 0),
            Expense(date: d(-9), title: "School field trip", category: .school, amount: 35, paidBy: 1),
            Expense(date: d(-15), title: "Winter jackets", category: .clothing, amount: 180, paidBy: 1, settled: true),
            Expense(date: d(-20), title: "After-school care – March", category: .childcare, amount: 410, paidBy: 0, myShare: 60),
        ]
        x.journal = [
            JournalEntry(date: d(-1, 20), tag: .childNote, text: "Leo said he loved the new soccer coach. Mia finished her science project."),
            JournalEntry(date: d(-3, 19), tag: .communication, text: "Alex asked to swap next Friday for a work trip. I agreed; Alex takes the following Saturday instead."),
            JournalEntry(date: d(-7, 9), tag: .scheduleChange, text: "Agreed spring break split: first half with me, second half with Alex."),
        ]
        data = x
    }
}
