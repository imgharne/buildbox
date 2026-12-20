import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: KidneyStore
    @State private var day = Date()
    @State private var adding = false
    @State private var editing: LogEntry?
    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    dayBar
                    minerals
                    proteinFluid
                    ForEach(Meal.allCases) { mealCard($0) }
                    Text("Values are estimates. Follow your renal dietitian's advice.").font(.caption2).foregroundStyle(Theme.dim).padding(.top, 4)
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Today")
            .toolbar { Button { adding = true } label: { Image(systemName: "plus.circle.fill").font(.title3) }.accessibilityLabel(Text("Add food")) }
            .sheet(isPresented: $adding) { NavigationStack { FoodPicker(day: day) } }
            .sheet(item: $editing) { e in EntryEditor(entry: e) }
        }
    }

    private var dayBar: some View {
        HStack {
            Button { day = cal.date(byAdding: .day, value: -1, to: day)! } label: { Image(systemName: "chevron.left") }
            Spacer()
            Text(cal.isDateInToday(day) ? L("Today") : day.formatted(.dateTime.weekday(.wide).month().day())).font(.headline)
            Spacer()
            Button { day = cal.date(byAdding: .day, value: 1, to: day)! } label: { Image(systemName: "chevron.right") }.disabled(cal.isDateInToday(day))
        }
        .foregroundStyle(Theme.ink).padding(.horizontal, 4)
    }

    private var minerals: some View {
        HStack(spacing: 8) {
            ForEach([Nutrient.potassium, .sodium, .phosphorus]) { n in
                let v = store.total(n, on: day), lim = store.limit(n)
                VStack(spacing: 8) {
                    Ring(value: v / max(lim, 1), color: n.color, size: 92) {
                        VStack(spacing: 0) {
                            Text(verbatim: "\(Int(v))").font(Theme.mono(17, .bold)).foregroundStyle(v > lim ? Theme.bad : Theme.ink).minimumScaleFactor(0.6)
                            Text(verbatim: "/ \(Int(lim))").font(Theme.mono(10)).foregroundStyle(Theme.dim)
                        }
                    }
                    HStack(spacing: 4) { ElementTile(n: n, size: 20); Text(n.title).font(.caption.bold()).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7) }
                    Text(v > lim ? String(format: L("%d mg over"), Int(v - lim)) : String(format: L("%d mg left"), Int(lim - v)))
                        .font(.caption2.weight(.semibold)).foregroundStyle(v > lim ? Theme.bad : Theme.dim)
                }.frame(maxWidth: .infinity)
            }
        }
        .report()
    }

    private var proteinFluid: some View {
        VStack(spacing: 14) {
            bar(.protein)
            bar(.fluid)
            HStack(spacing: 8) {
                ForEach([120, 240], id: \.self) { ml in
                    Button { store.add(Food(id: "water", category: .drink, name: "Water", serving: "\(ml) ml", grams: Double(ml), potassium: 0, sodium: 0, phosphorus: 0, protein: 0, fluid: Double(ml)), meal: .snack, date: entryDate) } label: {
                        Label(String(format: L("+%d ml water"), ml), systemImage: "drop.fill").font(.caption.bold())
                            .padding(.horizontal, 10).padding(.vertical, 7).background(Nutrient.fluid.color.opacity(0.14)).foregroundStyle(Nutrient.fluid.color).clipShape(Capsule())
                    }.buttonStyle(.plain)
                }
                Spacer()
            }
        }
        .report()
    }
    private var entryDate: Date { cal.isDateInToday(day) ? Date() : cal.date(bySettingHour: 12, minute: 0, second: 0, of: day)! }

    private func bar(_ n: Nutrient) -> some View {
        let v = store.total(n, on: day), lim = store.limit(n)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                ElementTile(n: n, size: 22)
                Text(n.title).font(.subheadline.bold())
                Spacer()
                Text(verbatim: "\(n == .protein ? String(format: "%.0f", v) : String(Int(v))) / \(Int(lim)) \(n.unit)").font(Theme.mono(13)).foregroundStyle(v > lim ? Theme.bad : Theme.ink)
            }.foregroundStyle(Theme.ink)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.rule)
                    Capsule().fill(v > lim ? Theme.bad : n.color).frame(width: g.size.width * min(1, v / max(lim, 1)))
                }
            }.frame(height: 10)
        }
    }

    private func mealCard(_ m: Meal) -> some View {
        let es = store.entries(on: day).filter { $0.meal == m }.sorted { $0.date < $1.date }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LocalizedStringKey(m.titleKey)).font(Theme.display(17)).foregroundStyle(Theme.ink)
                Spacer()
                if !es.isEmpty { Text(verbatim: "K \(Int(es.reduce(0) { $0 + $1.value(.potassium) }))  Na \(Int(es.reduce(0) { $0 + $1.value(.sodium) }))  P \(Int(es.reduce(0) { $0 + $1.value(.phosphorus) }))").font(Theme.mono(10)).foregroundStyle(Theme.dim) }
            }
            if es.isEmpty { Text("Nothing logged").font(.footnote).foregroundStyle(Theme.dim) }
            ForEach(es) { e in
                Button { editing = e } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.food.displayName).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(1)
                            Text(verbatim: (e.servings == 1 ? "" : "\(e.servings.formatted()) × ") + e.food.displayServing).font(.caption).foregroundStyle(Theme.dim)
                        }
                        Spacer()
                        HStack(spacing: 4) { LevelDot(level: e.food.level(.potassium)); LevelDot(level: e.food.level(.sodium)); LevelDot(level: e.food.level(.phosphorus)) }
                    }
                }.buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).report(Theme.rule)
    }
}

struct EntryEditor: View {
    @EnvironmentObject var store: KidneyStore
    @Environment(\.dismiss) private var dismiss
    @State var entry: LogEntry
    var body: some View {
        NavigationStack {
            Form {
                Section { Text(entry.food.displayName).font(.headline) }
                Stepper(value: $entry.servings, in: 0.25...10, step: 0.25) { Text(String(format: L("%@ × %@"), entry.servings.formatted(), entry.food.displayServing)) }
                Picker("Meal", selection: $entry.meal) { ForEach(Meal.allCases) { Text(LocalizedStringKey($0.titleKey)).tag($0) } }
                Section { NutrientTable(food: entry.food, servings: entry.servings) }
                Button("Remove from log", role: .destructive) { store.data.log.removeAll { $0.id == entry.id }; dismiss() }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Logged food").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if let i = store.data.log.firstIndex(where: { $0.id == entry.id }) { store.data.log[i] = entry }; dismiss() }.bold()
                }
            }
        }
    }
}

struct NutrientTable: View {
    let food: Food
    var servings: Double = 1
    var body: some View {
        ForEach(Nutrient.allCases) { n in
            HStack {
                ElementTile(n: n, size: 24)
                Text(n.title)
                Spacer()
                let v = food.value(n) * servings
                Text(verbatim: (n == .protein ? String(format: "%.1f", v) : String(Int(v.rounded()))) + " " + n.unit).font(Theme.mono(14))
                if let l = food.level(n) { LevelDot(level: l) } else { Color.clear.frame(width: 9) }
            }
        }
    }
}
