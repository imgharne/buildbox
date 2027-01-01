import Foundation
import SwiftUI
import Combine

struct Client: Identifiable, Codable, Hashable {
    var id = UUID(); var name: String; var email = ""; var address = ""
}
struct Project: Identifiable, Codable, Hashable {
    var id = UUID(); var name: String; var clientID: UUID?; var rate: Double; var color: Int; var archived = false
}
struct Entry: Identifiable, Codable, Hashable {
    var id = UUID(); var projectID: UUID; var start: Date; var end: Date?; var note = ""; var billable = true
    var isRunning: Bool { end == nil }
    func duration(now: Date = Date()) -> TimeInterval { (end ?? now).timeIntervalSince(start) }
}
struct Profile: Codable {
    var name = ""; var business = ""; var email = ""; var address = ""
    var currency = Locale.current.currency?.identifier ?? "USD"
    var roundingMinutes = 0          // 0, 6, 15
    var invoicePrefix = "INV-"; var nextInvoice = 1; var taxPercent = 0.0; var paymentNote = ""
}

@MainActor
final class TimeStore: ObservableObject {
    static let shared = TimeStore()
    @Published var clients: [Client] = [] { didSet { save() } }
    @Published var projects: [Project] = [] { didSet { save() } }
    @Published var entries: [Entry] = [] { didSet { save() } }
    @Published var profile = Profile() { didSet { save() } }
    private var loading = true

    private struct Snapshot: Codable { var clients: [Client]; var projects: [Project]; var entries: [Entry]; var profile: Profile }
    private var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("timetracker.json") }

    private init() {
        if let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snapshot.self, from: d) {
            clients = s.clients; projects = s.projects; entries = s.entries; profile = s.profile
        }
        loading = false
    }
    private func save() {
        guard !loading else { return }
        if let d = try? JSONEncoder().encode(Snapshot(clients: clients, projects: projects, entries: entries, profile: profile)) { try? d.write(to: url, options: .atomic) }
    }

    // MARK: timer
    var running: Entry? { entries.first { $0.isRunning } }
    func start(_ project: Project) {
        stop()
        entries.append(Entry(projectID: project.id, start: Date()))
    }
    func stop() {
        guard let i = entries.firstIndex(where: { $0.isRunning }) else { return }
        entries[i].end = Date()
        if entries[i].duration() < 5 { entries.remove(at: i) }
    }
    func project(_ id: UUID) -> Project? { projects.first { $0.id == id } }
    func client(_ id: UUID?) -> Client? { guard let id else { return nil }; return clients.first { $0.id == id } }
    var activeProjects: [Project] { projects.filter { !$0.archived } }

    // MARK: math
    func rounded(_ t: TimeInterval) -> TimeInterval {
        let r = Double(profile.roundingMinutes * 60); guard r > 0 else { return t }
        return (t / r).rounded(.up) * r
    }
    func billed(_ e: Entry, now: Date = Date()) -> TimeInterval { rounded(e.duration(now: now)) }
    func earnings(_ e: Entry, now: Date = Date()) -> Double {
        guard e.billable, let p = project(e.projectID) else { return 0 }
        return billed(e, now: now) / 3600 * p.rate
    }
    func entries(in range: ClosedRange<Date>) -> [Entry] {
        entries.filter { range.contains($0.start) }.sorted { $0.start > $1.start }
    }
    func money(_ v: Double) -> String { v.formatted(.currency(code: profile.currency)) }

    func deleteAll() { clients = []; projects = []; entries = []; profile = Profile(); try? FileManager.default.removeItem(at: url) }

    func loadDemo() {
        loading = true
        let acme = Client(name: "Acme Studio", email: "billing@acme.studio", address: "120 Market St, San Francisco")
        let north = Client(name: "Northwind Co.", email: "ap@northwind.co")
        clients = [acme, north]
        let p1 = Project(name: "Brand website", clientID: acme.id, rate: 85, color: 0)
        let p2 = Project(name: "Mobile app UI", clientID: north.id, rate: 95, color: 1)
        let p3 = Project(name: "Client calls", clientID: acme.id, rate: 60, color: 2)
        let p4 = Project(name: "Admin", clientID: nil, rate: 0, color: 7)
        projects = [p1, p2, p3, p4]
        var e: [Entry] = []
        let cal = Calendar.current
        for d in 0..<13 {
            guard let day = cal.date(byAdding: .day, value: -d, to: cal.startOfDay(for: Date())), !cal.isDateInWeekend(day) || d == 0 else { continue }
            let plan: [(Project, Double, Double, String)] = [(p1, 9, 2.5, "Homepage layout"), (p2, 12, 3.25, "Checkout flow"), (p3, 15.5, 0.75, "Weekly sync"), (p4, 16.5, 0.5, "")]
            for (i, x) in plan.enumerated() where d > 0 || i < 2 {
                let s = day.addingTimeInterval(x.1 * 3600 + Double((d * 7) % 20) * 60)
                e.append(Entry(projectID: x.0.id, start: s, end: s.addingTimeInterval(x.2 * 3600 - Double(d % 3) * 600), note: x.3, billable: x.0.rate > 0))
            }
        }
        if let last = e.firstIndex(where: { cal.isDateInToday($0.start) && $0.projectID == p2.id }) { e[last].end = nil; e[last].start = Date().addingTimeInterval(-4932) }
        entries = e
        profile = Profile(name: "Jordan Lee", business: "Jordan Lee Design", email: "hello@jordanlee.design", address: "Oakland, CA", currency: "USD", roundingMinutes: 6, invoicePrefix: "JL-", nextInvoice: 24, taxPercent: 0, paymentNote: "Payment due within 14 days.")
        loading = false; save()
    }
}
