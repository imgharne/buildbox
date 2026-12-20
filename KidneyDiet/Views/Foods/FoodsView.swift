import SwiftUI

struct FoodsView: View {
    var body: some View { NavigationStack { FoodPicker(day: nil) } }
}

/// Searchable food list. With a `day`, tapping a food logs it to that day.
struct FoodPicker: View {
    @EnvironmentObject var store: KidneyStore
    @Environment(\.dismiss) private var dismiss
    let day: Date?
    @State private var search = ""
    @State private var cat: FoodCategory?
    @State private var sort: Nutrient? = nil
    @State private var detail: Food?
    @State private var newFood = false

    private var list: [Food] {
        var l = store.foods.filter { f in
            (cat == nil || f.category == cat || (cat == .custom && f.category == .custom)) &&
            (search.isEmpty || f.displayName.localizedCaseInsensitiveContains(search) || f.name.localizedCaseInsensitiveContains(search))
        }
        if let s = sort { l.sort { $0.value(s) < $1.value(s) } }
        return l
    }

    var body: some View {
        List {
            if day != nil && search.isEmpty && cat == nil && !store.recent.isEmpty {
                Section("Recent") { ForEach(store.recent) { row($0) } }
            }
            if search.isEmpty && cat == nil {
                let favs = store.foods.filter { store.isFavorite($0) }
                if !favs.isEmpty { Section("Favourites") { ForEach(favs) { row($0) } } }
            }
            Section {
                ForEach(list) { row($0) }
            } header: {
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            chip(nil, "All", "square.grid.2x2")
                            ForEach(FoodCategory.allCases) { c in chip(c, c.titleKey, c.icon) }
                        }
                    }
                    HStack(spacing: 6) {
                        Text("Sort").font(.caption2.bold()).foregroundStyle(Theme.dim)
                        ForEach([Nutrient.potassium, .sodium, .phosphorus], id: \.self) { n in
                            Button { sort = sort == n ? nil : n } label: {
                                Text(String(format: L("Lowest %@"), n.symbol)).font(.caption2.bold()).padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(sort == n ? n.color : Theme.card).foregroundStyle(sort == n ? .white : Theme.ink).clipShape(Capsule())
                            }.buttonStyle(.plain)
                        }
                    }
                }.textCase(nil).padding(.vertical, 4)
            } footer: {
                Text("Ratings per serving: potassium low < 150 mg, high > 250 mg · sodium low < 140 mg, high > 400 mg · phosphorus low < 100 mg, high > 200 mg.")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden).background(Theme.bg)
        .searchable(text: $search, prompt: Text("Search foods"))
        .navigationTitle(day == nil ? "Foods" : "Add food")
        .toolbar {
            if day != nil { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            ToolbarItem(placement: .primaryAction) { Button { newFood = true } label: { Image(systemName: "plus") }.accessibilityLabel(Text("New food")) }
        }
        .sheet(item: $detail) { f in FoodDetail(food: f, day: day ?? Date()) }
        .sheet(isPresented: $newFood) { CustomFoodEditor() }
        .onAppear { if day == nil, ProcessInfo.processInfo.arguments.contains("-openFood"), detail == nil { detail = FoodDB.all.first { $0.name == "Banana, medium" } } }
    }

    private func chip(_ c: FoodCategory?, _ t: String, _ icon: String) -> some View {
        Button { cat = c } label: {
            Label(LocalizedStringKey(t), systemImage: icon).font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 6)
                .background(cat == c ? Theme.primary : Theme.card).foregroundStyle(cat == c ? .white : Theme.ink).clipShape(Capsule())
        }.buttonStyle(.plain)
    }

    private func row(_ f: Food) -> some View {
        Button { detail = f } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    Text(verbatim: f.displayServing + " · K \(Int(f.potassium)) · Na \(Int(f.sodium)) · P \(Int(f.phosphorus))").font(Theme.mono(10.5, .regular)).foregroundStyle(Theme.dim)
                }
                Spacer()
                HStack(spacing: 5) { LevelDot(level: f.level(.potassium)); LevelDot(level: f.level(.sodium)); LevelDot(level: f.level(.phosphorus)) }
            }
        }
        .listRowBackground(Theme.card)
    }
}

struct FoodDetail: View {
    @EnvironmentObject var store: KidneyStore
    @Environment(\.dismiss) private var dismiss
    let food: Food
    let day: Date
    @State private var servings: Double = 1
    @State private var meal: Meal = .now
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(food.displayName).font(Theme.display(22)).foregroundStyle(Theme.ink)
                        Text(food.displayServing).font(.subheadline).foregroundStyle(Theme.dim)
                        HStack(spacing: 8) {
                            ForEach([Nutrient.potassium, .sodium, .phosphorus], id: \.self) { n in
                                if let l = food.level(n) {
                                    VStack(spacing: 4) {
                                        ElementTile(n: n, size: 30)
                                        Text(LocalizedStringKey(l.titleKey)).font(.caption.bold()).foregroundStyle(l.color)
                                    }.frame(maxWidth: .infinity).padding(.vertical, 8).background(l.color.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                    }.padding(.vertical, 4)
                }
                Section {
                    Stepper(value: $servings, in: 0.25...10, step: 0.25) { Text(String(format: L("%@ × %@"), servings.formatted(), food.displayServing)) }
                    Picker("Meal", selection: $meal) { ForEach(Meal.allCases) { Text(LocalizedStringKey($0.titleKey)).tag($0) } }
                }
                Section("Per portion") { NutrientTable(food: food, servings: servings) }
                Section {
                    Button { store.toggleFavorite(food) } label: { Label(store.isFavorite(food) ? "Remove from favourites" : "Add to favourites", systemImage: store.isFavorite(food) ? "star.slash" : "star") }
                    if food.category == .custom { Button("Delete this food", role: .destructive) { store.data.myFoods.removeAll { $0.id == food.id }; dismiss() } }
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                ThemedButton(title: "Add to log", icon: "plus") {
                    let cal = Calendar.current
                    store.add(food, servings: servings, meal: meal, date: cal.isDateInToday(day) ? Date() : cal.date(bySettingHour: 12, minute: 0, second: 0, of: day)!)
                    dismiss()
                }.padding(16).background(Theme.bg)
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct CustomFoodEditor: View {
    @EnvironmentObject var store: KidneyStore
    @Environment(\.dismiss) private var dismiss
    @State private var f = Food(id: UUID().uuidString, category: .custom, name: "", serving: "1 serving", grams: 100, potassium: 0, sodium: 0, phosphorus: 0, protein: 0, fluid: 0)
    var body: some View {
        NavigationStack {
            Form {
                Section { TextField("Food name", text: $f.name); TextField("Serving (e.g. 1 cup)", text: $f.serving) } footer: { Text("Copy the numbers from the nutrition label or from your dietitian.") }
                Section("Per serving") {
                    num(.potassium, $f.potassium); num(.sodium, $f.sodium); num(.phosphorus, $f.phosphorus); num(.protein, $f.protein); num(.fluid, $f.fluid)
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("New food").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.data.myFoods.append(f); dismiss() }.bold().disabled(f.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }
    }
    private func num(_ n: Nutrient, _ b: Binding<Double>) -> some View {
        HStack { ElementTile(n: n, size: 24); Text(n.title); Spacer(); TextField("0", value: b, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90); Text(verbatim: n.unit).foregroundStyle(Theme.dim) }
    }
}
