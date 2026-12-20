import SwiftUI
import Charts

struct ProgressTabView: View {
    @EnvironmentObject var store: QuizStore
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Accuracy by category").font(Theme.display(15)).foregroundStyle(Theme.ink)
                        Chart(Category.allCases) { c in
                            let acc = store.accuracy(store.questions(in: c)) ?? 0
                            BarMark(x: .value("Accuracy", acc * 100), y: .value("Category", L(c.titleKey)))
                                .foregroundStyle(acc < 0.65 ? Theme.coral : Theme.primary)
                                .annotation(position: .trailing) { Text("\(Int(acc * 100))%").font(.caption2.bold()).foregroundStyle(Theme.ink.opacity(0.7)) }
                        }
                        .chartXScale(domain: 0...115)
                        .frame(height: 300)
                        RuleMarkLegend()
                    }.themedCard()
                    if let w = store.weakest {
                        HStack(spacing: 12) {
                            Image(systemName: "target").font(.title2).foregroundStyle(Theme.coral)
                            VStack(alignment: .leading) {
                                Text("Focus next").font(.caption.bold()).foregroundStyle(Theme.ink.opacity(0.6))
                                Text(w.title).font(.headline).foregroundStyle(Theme.ink)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).themedCard()
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recent sessions").font(Theme.display(15)).foregroundStyle(Theme.ink)
                        if store.sessions.isEmpty { Text("Finish a quiz to see it here.").font(.footnote).foregroundStyle(Theme.ink.opacity(0.6)) }
                        ForEach(store.sessions.prefix(10)) { s in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(s.mode).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                                    Text(s.date, format: .dateTime.day().month().hour().minute()).font(.caption).foregroundStyle(Theme.ink.opacity(0.6))
                                }
                                Spacer()
                                Text("\(s.correct)/\(s.total)").font(.headline.monospacedDigit()).foregroundStyle(Double(s.correct) / Double(max(1, s.total)) >= 0.7 ? Theme.good : Theme.coral)
                            }
                            Divider()
                        }
                    }.themedCard()
                    DatePicker("My exam date", selection: Binding(get: { store.examDate ?? Date().addingTimeInterval(86400 * 30) }, set: { store.examDate = $0 }), in: Date()..., displayedComponents: .date)
                        .themedCard()
                }.padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Progress")
        }
    }
}

struct RuleMarkLegend: View {
    var body: some View {
        HStack(spacing: 14) {
            Label("On track (65%+)", systemImage: "circle.fill").foregroundStyle(Theme.primary)
            Label("Needs work", systemImage: "circle.fill").foregroundStyle(Theme.coral)
        }.font(.caption2)
    }
}

extension Category {
    var titleKey: String {
        switch self {
        case .moc: "Management of Care"; case .safety: "Safety & Infection Control"; case .health: "Health Promotion"
        case .psych: "Psychosocial Integrity"; case .basic: "Basic Care & Comfort"; case .pharm: "Pharmacology"
        case .risk: "Reduction of Risk"; case .physio: "Physiological Adaptation"
        }
    }
}
