import SwiftUI
import Charts

struct HistoryView: View {
    @EnvironmentObject var store: KidneyStore
    @State private var n: Nutrient = .potassium
    private let cal = Calendar.current
    private var days: [Date] { (0..<7).reversed().map { cal.date(byAdding: .day, value: -$0, to: cal.startOfDay(for: Date()))! } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("", selection: $n) { ForEach(Nutrient.allCases) { Text(verbatim: $0.symbol).tag($0) } }.pickerStyle(.segmented)
                    chart
                    summary
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Last 7 days")
        }
    }

    private var chart: some View {
        let lim = store.limit(n)
        return VStack(alignment: .leading, spacing: 10) {
            HStack { ElementTile(n: n, size: 28); Text(n.title).font(Theme.display(20)); Spacer(); Text(String(format: L("Limit %@ %@"), Int(lim).formatted(), n.unit)).font(Theme.mono(12)).foregroundStyle(Theme.dim) }
                .foregroundStyle(Theme.ink)
            Chart {
                ForEach(days, id: \.self) { d in
                    let v = store.total(n, on: d)
                    BarMark(x: .value("Day", d, unit: .day), y: .value(n.title, v))
                        .foregroundStyle(v > lim ? Theme.bad : n.color).cornerRadius(4)
                }
                RuleMark(y: .value("Limit", lim)).foregroundStyle(Theme.ink.opacity(0.6)).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .chartXAxis { AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
            .frame(height: 220)
        }
        .report(n.color)
    }

    private var summary: some View {
        let vals = days.map { store.total(n, on: $0) }
        let logged = days.filter { !store.entries(on: $0).isEmpty }.count
        let avg = logged == 0 ? 0 : vals.reduce(0, +) / Double(logged)
        let over = zip(days, vals).filter { !store.entries(on: $0.0).isEmpty && $0.1 > store.limit(n) }.count
        return VStack(spacing: 12) {
            HStack {
                stat(Int(avg).formatted() + " " + n.unit, "Daily average")
                stat("\(logged)/7", "Days logged")
                stat("\(over)", "Days over")
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text("Top sources this week").font(.subheadline.bold()).foregroundStyle(Theme.ink)
                let entries = store.data.log.filter { $0.date >= days[0] }
                let grouped = Dictionary(grouping: entries, by: { $0.food.id }).map { ($0.value[0].food, $0.value.reduce(0) { $0 + $1.value(n) }) }.sorted { $0.1 > $1.1 }.prefix(5)
                if grouped.isEmpty { Text("Nothing logged this week").font(.footnote).foregroundStyle(Theme.dim) }
                ForEach(Array(grouped), id: \.0.id) { f, v in
                    HStack { Text(f.displayName).font(.footnote).foregroundStyle(Theme.ink).lineLimit(1); Spacer(); Text(verbatim: "\(Int(v)) \(n.unit)").font(Theme.mono(12)).foregroundStyle(Theme.dim) }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .report(Theme.rule)
    }
    private func stat(_ v: String, _ l: LocalizedStringKey) -> some View {
        VStack(spacing: 3) { Text(verbatim: v).font(Theme.mono(16, .bold)).foregroundStyle(Theme.ink).minimumScaleFactor(0.6).lineLimit(1); Text(l).font(.caption2.bold()).textCase(.uppercase).foregroundStyle(Theme.dim) }.frame(maxWidth: .infinity)
    }
}

struct LimitsView: View {
    @EnvironmentObject var store: KidneyStore
    var body: some View {
        Form {
            Section {
                Picker("Plan", selection: Binding(get: { store.data.plan }, set: { store.setPlan($0) })) {
                    ForEach(Plan.allCases) { Text(LocalizedStringKey($0.titleKey)).tag($0) }
                }.pickerStyle(.inline).labelsHidden()
            } header: { Text("Starting point") } footer: { Text("Presets are common starting values only. Your care team may set different limits; enter theirs below.") }
            Section("Daily limits") {
                ForEach(Nutrient.allCases) { n in
                    HStack {
                        ElementTile(n: n, size: 26); Text(n.title); Spacer()
                        TextField("0", value: Binding(get: { store.limit(n) }, set: { store.data.limits[n.rawValue] = $0; store.data.plan = .custom }), format: .number)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 90).font(Theme.mono(15))
                        Text(verbatim: n.unit).foregroundStyle(Theme.dim).frame(width: 28, alignment: .leading)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("My daily limits")
    }
}
