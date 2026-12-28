import SwiftUI

struct PantryView: View {
    @EnvironmentObject var store: CostStore
    @State private var editing: Material?
    @State private var search = ""
    var body: some View {
        NavigationStack {
            List {
                ForEach(store.categories, id: \.self) { c in
                    let ms = store.data.materials.filter { $0.category == c && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
                    if !ms.isEmpty {
                        Section(header: Text(verbatim: c.isEmpty ? L("Other") : c)) {
                            ForEach(ms) { m in
                                Button { editing = m } label: { MaterialRow(m: m) }.listRowBackground(Theme.card)
                            }
                            .onDelete { idx in let ids = idx.map { ms[$0].id }; store.data.materials.removeAll { ids.contains($0.id) } }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(LocalizedStringKey(AppKind.pantryTitle))
            .searchable(text: $search)
            .toolbar { Button { editing = Material(category: store.categories.first ?? "") } label: { Image(systemName: "plus.circle.fill").font(.title3) }.accessibilityLabel(Text(LocalizedStringKey(AppKind.addMaterial))) }
            .sheet(item: $editing) { MaterialEditor(m: $0) }
        }
    }
}

struct MaterialRow: View {
    @EnvironmentObject var store: CostStore
    let m: Material
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: m.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(verbatim: "\(store.money(m.packPrice)) / \(m.packSize.formatted()) \(m.unit.label)").font(.caption).foregroundStyle(Theme.dim)
            }
            Spacer()
            Text(verbatim: unitCost).font(Theme.mono(13)).foregroundStyle(Theme.accent)
        }
    }
    private var unitCost: String {
        let base: (Double, String) = m.unit.family == 0 ? (m.unit == .oz || m.unit == .lb ? (28.3495, "oz") : (1, "g")) : m.unit.family == 1 ? (m.unit == .flOz || m.unit == .cup ? (29.5735, "fl oz") : (1, "ml")) : (1, L("each"))
        let v = m.costPerBase * base.0
        return (v < 0.1 ? String(format: "%.4f", v) : store.money(v)) + " / " + base.1
    }
}

struct MaterialEditor: View {
    @EnvironmentObject var store: CostStore
    @Environment(\.dismiss) private var dismiss
    @State var m: Material
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $m.name)
                    TextField("Category", text: $m.category)
                    if !store.categories.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack { ForEach(store.categories.filter { !$0.isEmpty }, id: \.self) { c in
                                Button(c) { m.category = c }.font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(m.category == c ? Theme.accent : Theme.bg).foregroundStyle(m.category == c ? .white : Theme.ink).clipShape(Capsule())
                            } }
                        }.buttonStyle(.plain)
                    }
                }
                Section {
                    HStack { Text("Price paid"); Spacer(); TextField("0", value: $m.packPrice, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100) }
                    HStack {
                        Text("Package size"); Spacer()
                        TextField("1", value: $m.packSize, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Picker("", selection: $m.unit) { ForEach(Unit.allCases) { Text($0.label).tag($0) } }.labelsHidden().frame(width: 90)
                    }
                } header: { Text("What you paid") } footer: { Text("Enter the price and size from the receipt. The cost per gram, ml or piece is worked out for you.") }
                if store.usedIn(m) > 0 { Section { Text(String(format: L("Used in %d items"), store.usedIn(m))).foregroundStyle(Theme.dim) } }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(LocalizedStringKey(AppKind.materialTitle)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(m); dismiss() }.bold().disabled(m.name.isEmpty) }
            }
        }
    }
}

struct MaterialPicker: View {
    @EnvironmentObject var store: CostStore
    @Environment(\.dismiss) private var dismiss
    let onPick: (Material) -> Void
    @State private var search = ""
    @State private var adding = false
    var body: some View {
        NavigationStack {
            List {
                ForEach(store.categories, id: \.self) { c in
                    let ms = store.data.materials.filter { $0.category == c && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
                    if !ms.isEmpty {
                        Section(header: Text(verbatim: c.isEmpty ? L("Other") : c)) {
                            ForEach(ms) { m in Button { onPick(m); dismiss() } label: { MaterialRow(m: m) }.listRowBackground(Theme.card) }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .searchable(text: $search)
            .navigationTitle(LocalizedStringKey(AppKind.addMaterial)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { Button { adding = true } label: { Image(systemName: "plus") } }
            }
            .sheet(isPresented: $adding) { MaterialEditor(m: Material(category: store.categories.first ?? "")) }
        }
    }
}

struct PricingSettingsView: View {
    @EnvironmentObject var store: CostStore
    private let currencies = ["USD", "CAD", "EUR", "GBP", "AUD", "NZD", "CHF", "SEK", "NOK", "DKK", "PLN", "UAH", "RUB", "KZT", "CNY", "AED", "SAR", "MXN", "BRL", "ZAR", "INR", "JPY"]
    var body: some View {
        Form {
            Section {
                num("Hourly rate for your time", $store.data.settings.hourlyRate)
                num("Overhead % (utilities, wear, fees)", $store.data.settings.overheadPercent)
                num("Default markup %", $store.data.settings.markup)
            } header: { Text("Pricing") } footer: { Text("Price = (materials + your time + extras + overhead) ÷ quantity, plus your markup.") }
            if AppKind.showsWholesale {
                Section {
                    num("Wholesale = cost ×", $store.data.settings.wholesaleFactor)
                    num("Retail = wholesale ×", $store.data.settings.retailFactor)
                } header: { Text("Wholesale & retail") } footer: { Text("The common maker formula is cost × 2 for wholesale and wholesale × 2 for retail.") }
            }
            if AppKind.usesMachine {
                Section("Printer defaults") {
                    num("Printer power (W)", $store.data.settings.watts)
                    num("Electricity per kWh", $store.data.settings.kwhPrice)
                    num("Wear per hour", $store.data.settings.wearPerHour)
                    num("Failure rate %", $store.data.settings.failurePercent)
                }
            }
            Section("Currency") { Picker("Currency", selection: $store.data.settings.currency) { ForEach(currencies, id: \.self) { Text($0).tag($0) } } }
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("Pricing")
    }
    private func num(_ l: LocalizedStringKey, _ b: Binding<Double>) -> some View {
        HStack { Text(l); Spacer(); TextField("0", value: b, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90).font(Theme.mono(15)) }
    }
}
