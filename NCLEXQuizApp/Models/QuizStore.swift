import Foundation
import SwiftUI
import Combine

struct Question: Codable, Identifiable, Hashable {
    let id: Int; let c: String; let q: String; let o: [String]; let a: [Int]; let r: String
    var isSATA: Bool { a.count > 1 }
}

enum Category: String, CaseIterable, Identifiable {
    case moc, safety, health, psych, basic, pharm, risk, physio
    var id: String { rawValue }
    var title: LocalizedStringKey {
        switch self {
        case .moc: "Management of Care"; case .safety: "Safety & Infection Control"; case .health: "Health Promotion"
        case .psych: "Psychosocial Integrity"; case .basic: "Basic Care & Comfort"; case .pharm: "Pharmacology"
        case .risk: "Reduction of Risk"; case .physio: "Physiological Adaptation"
        }
    }
    var icon: String {
        switch self {
        case .moc: "person.3.fill"; case .safety: "shield.lefthalf.filled"; case .health: "figure.and.child.holdinghands"; case .psych: "brain.head.profile"
        case .basic: "bed.double.fill"; case .pharm: "pills.fill"; case .risk: "waveform.path.ecg"; case .physio: "heart.text.square.fill"
        }
    }
}

struct AnswerRecord: Codable { var correct: Bool; var date: Date }
struct SessionRecord: Codable, Identifiable { var id = UUID(); var date = Date(); var mode: String; var total: Int; var correct: Int }

@MainActor
final class QuizStore: ObservableObject {
    static let shared = QuizStore()
    let questions: [Question]
    @Published var answers: [Int: AnswerRecord] = [:] { didSet { save() } }
    @Published var bookmarks: Set<Int> = [] { didSet { save() } }
    @Published var sessions: [SessionRecord] = [] { didSet { save() } }
    @Published var examDate: Date? { didSet { save() } }
    private var loading = true

    private struct Snapshot: Codable { var answers: [Int: AnswerRecord]; var bookmarks: Set<Int>; var sessions: [SessionRecord]; var examDate: Date? }
    private var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("progress.json") }

    private init() {
        if let u = Bundle.main.url(forResource: "questions", withExtension: "json"), let d = try? Data(contentsOf: u), let q = try? JSONDecoder().decode([Question].self, from: d) { questions = q } else { questions = [] }
        if let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snapshot.self, from: d) { answers = s.answers; bookmarks = s.bookmarks; sessions = s.sessions; examDate = s.examDate }
        loading = false
    }
    private func save() {
        guard !loading else { return }
        if let d = try? JSONEncoder().encode(Snapshot(answers: answers, bookmarks: bookmarks, sessions: sessions, examDate: examDate)) { try? d.write(to: url, options: .atomic) }
    }

    func questions(in c: Category) -> [Question] { questions.filter { $0.c == c.rawValue } }
    func accuracy(_ list: [Question]) -> Double? {
        let r = list.compactMap { answers[$0.id] }; guard !r.isEmpty else { return nil }
        return Double(r.filter(\.correct).count) / Double(r.count)
    }
    var answeredCount: Int { answers.count }
    var overallAccuracy: Double? { accuracy(questions) }
    /// Readiness: accuracy weighted by how much of the bank has been covered.
    var readiness: Int {
        guard let acc = overallAccuracy else { return 0 }
        let coverage = min(1, Double(answeredCount) / Double(max(1, questions.count)))
        return Int((acc * (0.6 + 0.4 * coverage)) * 100)
    }
    var weakest: Category? {
        Category.allCases.compactMap { c in accuracy(questions(in: c)).map { (c, $0) } }.min { $0.1 < $1.1 }?.0
    }
    var streak: Int {
        let cal = Calendar.current; let days = Set(answers.values.map { cal.startOfDay(for: $0.date) })
        var d = cal.startOfDay(for: Date()); var n = 0
        if !days.contains(d) { d = cal.date(byAdding: .day, value: -1, to: d)! }
        while days.contains(d) { n += 1; d = cal.date(byAdding: .day, value: -1, to: d)! }
        return n
    }
    var questionOfTheDay: Question? {
        guard !questions.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return questions[day % questions.count]
    }

    func record(_ q: Question, correct: Bool) { answers[q.id] = AnswerRecord(correct: correct, date: Date()) }

    func build(_ mode: QuizMode) -> [Question] {
        switch mode {
        case .quick: return Array(questions.shuffled().prefix(10))
        case .category(let c): return questions(in: c).shuffled()
        case .weak: return Array(questions.filter { answers[$0.id]?.correct != true }.shuffled().prefix(15))
        case .bookmarks: return questions.filter { bookmarks.contains($0.id) }
        case .exam: return Array(questions.shuffled().prefix(75))
        case .single(let q): return [q]
        }
    }

    func deleteAll() { answers = [:]; bookmarks = []; sessions = []; examDate = nil; try? FileManager.default.removeItem(at: url) }

    func loadDemo() {
        loading = true
        var rng = SystemRandomNumberGenerator(); var a: [Int: AnswerRecord] = [:]
        for (i, q) in questions.enumerated() where i % 4 != 3 {
            let pc: Double = ["pharm": 0.58, "risk": 0.66, "physio": 0.71][q.c] ?? 0.84
            a[q.id] = AnswerRecord(correct: Double.random(in: 0...1, using: &rng) < pc, date: Date().addingTimeInterval(-Double(i % 9) * 86400))
        }
        answers = a; bookmarks = [3, 17, 45, 60]
        sessions = (0..<6).map { SessionRecord(date: Date().addingTimeInterval(-Double($0) * 86400), mode: ["Quick 10", "Pharmacology", "Exam", "Weak areas"][$0 % 4], total: 10 + $0 * 2, correct: 7 + $0) }
        examDate = Calendar.current.date(byAdding: .day, value: 23, to: Date())
        loading = false; save()
    }
}

enum QuizMode: Hashable {
    case quick, category(Category), weak, bookmarks, exam, single(Question)
    var label: String {
        switch self { case .quick: L("Quick 10"); case .category: L("Category practice"); case .weak: L("Weak areas"); case .bookmarks: L("Bookmarks"); case .exam: L("Exam simulation"); case .single: L("Question of the day") }
    }
}
