import SwiftUI
import PhotosUI

struct ProductsView: View {
    @EnvironmentObject var store: CostStore
    @State private var editing: Product?
    @State private var search = ""
    private var list: [Product] {
        store.data.products.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
             .sorted { $0.favorite != $1.favorite ? $0.favorite : $0.created > $1.created }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if store.data.products.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: AppKind.productIcon).font(.system(size: 44)).foregroundStyle(Theme.dim)
                            Text(LocalizedStringKey(AppKind.emptyTitle)).font(.headline).foregroundStyle(Theme.ink)
                            Text(LocalizedStringKey(AppKind.emptyText)).font(.subheadline).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                            ThemedButton(title: LocalizedStringKey(AppKind.newProduct), icon: "plus") { editing = Product() }.padding(.top, 8)
                        }.padding(.vertical, 50).padding(.horizontal, 20)
                    }
                    ForEach(list) { p in
                        Button { editing = p } label: { ProductRow(p: p) }.buttonStyle(.plain)
                            .contextMenu {
                                Button { var x = p; x.favorite.toggle(); store.upsert(x) } label: { Label(p.favorite ? "Unpin" : "Pin to top", systemImage: "pin") }
                                Button { var x = p; x.id = UUID(); x.name += " " + L("(copy)"); x.created = Date(); store.upsert(x) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                                Button("Delete", role: .destructive) { store.data.products.removeAll { $0.id == p.id } }
                            }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(LocalizedStringKey(AppKind.productsTitle))
            .searchable(text: $search)
            .toolbar { Button { editing = Product() } label: { Image(systemName: "plus.circle.fill").font(.title3) }.accessibilityLabel(Text(LocalizedStringKey(AppKind.newProduct))) }
            .fullScreenCover(item: $editing) { ProductEditor(p: $0) }
            .onAppear { let args = ProcessInfo.processInfo.arguments; if editing == nil { if args.contains("-openProduct") { editing = store.data.products.first } else if args.contains("-openProduct2"), store.data.products.count > 1 { editing = store.data.products[1] } } }
        }
    }
}

struct ProductRow: View {
    @EnvironmentObject var store: CostStore
    let p: Product
    var body: some View {
        let b = store.breakdown(p)
        HStack(spacing: 14) {
            Group {
                if let d = p.photo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFill() }
                else { ZStack { Theme.accent.opacity(0.15); Image(systemName: AppKind.productIcon).font(.title2).foregroundStyle(Theme.accent) } }
            }
            .frame(width: 58, height: 58).clipShape(RoundedRectangle(cornerRadius: Theme.radius * 0.7))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    if p.favorite { Image(systemName: "pin.fill").font(.caption2).foregroundStyle(Theme.accent) }
                    Text(verbatim: p.name.isEmpty ? L("Untitled") : p.name).font(.headline).foregroundStyle(Theme.ink).lineLimit(1)
                }
                Text(String(format: L("Cost %@ · %@ %@"), store.money(b.perUnit), AppKind.yieldText(p.yield), "")).font(.caption).foregroundStyle(Theme.dim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: store.money(b.price)).font(Theme.display(20)).foregroundStyle(Theme.ink)
                Text(LocalizedStringKey(AppKind.perUnitLabel)).font(.caption2).foregroundStyle(Theme.dim)
            }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading).panel()
    }
}

struct ProductEditor: View {
    @EnvironmentObject var store: CostStore
    @Environment(\.dismiss) private var dismiss
    @State var p: Product
    @State private var pickMaterial = false
    @State private var photo: PhotosPickerItem?

    var body: some View {
        let b = store.breakdown(p)
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $photo, matching: .images) {
                            Group {
                                if let d = p.photo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFill() }
                                else { ZStack { Theme.accent.opacity(0.15); Image(systemName: "camera.fill").foregroundStyle(Theme.accent) } }
                            }.frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        TextField(LocalizedStringKey(AppKind.namePlaceholder), text: $p.name).font(.headline)
                    }
                    Stepper(value: $p.yield, in: 1...10000, step: 1) { Text(AppKind.yieldText(p.yield)) }
                }
                if AppKind.usesMachine {
                    Section(LocalizedStringKey(AppKind.machineTitle)) {
                        HStack { Text("Print time"); Spacer(); HourMinute(hours: $p.machine.hours) }
                        num("Printer power (W)", $p.machine.watts)
                        num("Electricity per kWh", $p.machine.kwhPrice)
                        num("Wear per hour", $p.machine.wearPerHour)
                        num("Failure rate %", $p.machine.failurePercent)
                    }
                }
                Section {
                    ForEach($p.usages) { $u in
                        if let m = store.material(u.materialID) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: m.name).font(.subheadline)
                                    Text(verbatim: store.money(m.cost(u.amount, u.unit))).font(.caption).foregroundStyle(Theme.dim)
                                }
                                Spacer()
                                TextField("0", value: $u.amount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                                Picker("", selection: $u.unit) { ForEach(m.unit.compatible) { Text($0.label).tag($0) } }.labelsHidden().frame(width: 80)
                            }
                        }
                    }
                    .onDelete { p.usages.remove(atOffsets: $0) }
                    Button { pickMaterial = true } label: { Label(LocalizedStringKey(AppKind.addMaterial), systemImage: "plus") }
                } header: { Text(LocalizedStringKey(AppKind.materialsTitle)) } footer: { Text(String(format: L("Materials: %@"), store.money(b.materials))) }
                Section {
                    HStack { Text("Time"); Spacer(); HourMinute(hours: Binding(get: { p.laborMinutes / 60 }, set: { p.laborMinutes = $0 * 60 })) }
                } header: { Text("Your time") } footer: { Text(String(format: L("At %@ per hour: %@"), store.money(store.data.settings.hourlyRate), store.money(b.labor))) }
                Section {
                    ForEach($p.extras) { $e in
                        HStack {
                            TextField("Item", text: $e.name)
                            TextField("0", value: $e.amount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                            Picker("", selection: $e.perUnit) { Text(verbatim: AppKind.eachShort).tag(true); Text("total").tag(false) }.labelsHidden().pickerStyle(.menu).frame(width: 96)
                        }
                    }
                    .onDelete { p.extras.remove(atOffsets: $0) }
                    Button { p.extras.append(Extra(name: "", amount: 0, perUnit: true)) } label: { Label(LocalizedStringKey(AppKind.addExtra), systemImage: "plus") }
                } header: { Text(LocalizedStringKey(AppKind.extrasTitle)) }
                Section("Profit") {
                    Stepper(value: Binding(get: { p.markup ?? store.data.settings.markup }, set: { p.markup = $0 }), in: 0...500, step: 5) {
                        Text(String(format: L("Markup %d%%"), Int(p.markup ?? store.data.settings.markup)))
                    }
                }
                Section { BreakdownCard(b: b, yield: p.yield) }
                Section("Notes") { TextField("Notes", text: $p.notes, axis: .vertical) }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(LocalizedStringKey(AppKind.productTitle)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(p); dismiss() }.bold() }
            }
            .sheet(isPresented: $pickMaterial) { MaterialPicker { m in p.usages.append(Usage(materialID: m.id, amount: 0, unit: m.unit)) } }
            .onChange(of: photo) { _, it in Task { if let d = try? await it?.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                let s = min(1, 800 / max(img.size.width, img.size.height)); let r = UIGraphicsImageRenderer(size: CGSize(width: img.size.width * s, height: img.size.height * s))
                p.photo = r.image { _ in img.draw(in: CGRect(origin: .zero, size: r.format.bounds.size)) }.jpegData(compressionQuality: 0.8) } } }
            .onAppear {
                if p.markup == nil { p.markup = store.data.settings.markup }
                if AppKind.usesMachine && p.machine.watts == 0 { let s = store.data.settings; p.machine.watts = s.watts; p.machine.kwhPrice = s.kwhPrice; p.machine.wearPerHour = s.wearPerHour; p.machine.failurePercent = s.failurePercent }
            }
        }
    }
    private func num(_ l: LocalizedStringKey, _ b: Binding<Double>) -> some View {
        HStack { Text(l); Spacer(); TextField("0", value: b, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90) }
    }
}

struct HourMinute: View {
    @Binding var hours: Double
    var body: some View {
        HStack(spacing: 4) {
            TextField("0", value: Binding(get: { Int(hours) }, set: { hours = Double($0) + hours.truncatingRemainder(dividingBy: 1) }), format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 44)
            Text(verbatim: "h").foregroundStyle(Theme.dim)
            TextField("0", value: Binding(get: { Int((hours.truncatingRemainder(dividingBy: 1) * 60).rounded()) }, set: { hours = Double(Int(hours)) + Double(min(59, max(0, $0))) / 60 }), format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 36)
            Text(verbatim: "min").foregroundStyle(Theme.dim)
        }
    }
}

struct BreakdownCard: View {
    @EnvironmentObject var store: CostStore
    let b: Breakdown
    let yield: Double
    var body: some View {
        VStack(spacing: 8) {
            row(AppKind.materialsTitle, b.materials)
            row("Your time", b.labor)
            if b.machine > 0 { row(AppKind.machineTitle, b.machine) }
            if b.extras > 0 { row(AppKind.extrasTitle, b.extras) }
            if b.overhead > 0 { row("Overhead", b.overhead) }
            Divider()
            row(yield > 1 ? "Total cost" : "Cost", b.total, bold: true)
            if yield > 1 { row(AppKind.costPerUnit, b.perUnit, bold: true) }
            VStack(spacing: 4) {
                Text(LocalizedStringKey(AppKind.priceLabel)).font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Theme.dim)
                Text(verbatim: store.money(b.price)).font(Theme.display(40)).foregroundStyle(Theme.accent)
                Text(String(format: L("Profit %@ %@"), store.money(b.profit), AppKind.perUnitShort)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                if yield > 1 { Text(String(format: L("Batch: %@ for %@"), store.money(b.price * yield), AppKind.yieldText(yield))).font(.caption).foregroundStyle(Theme.dim) }
                if AppKind.showsWholesale {
                    let s = store.data.settings
                    HStack(spacing: 16) {
                        tag("Wholesale", b.perUnit * s.wholesaleFactor)
                        tag("Retail", b.perUnit * s.wholesaleFactor * s.retailFactor)
                    }.padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
        }
        .padding(.vertical, 4)
    }
    private func row(_ l: String, _ v: Double, bold: Bool = false) -> some View {
        HStack { Text(LocalizedStringKey(l)).fontWeight(bold ? .bold : .regular); Spacer(); Text(verbatim: store.money(v)).font(Theme.mono(15, bold ? .bold : .regular)) }.foregroundStyle(Theme.ink)
    }
    private func tag(_ l: LocalizedStringKey, _ v: Double) -> some View {
        VStack(spacing: 2) { Text(l).font(.caption2.bold()).textCase(.uppercase).foregroundStyle(Theme.dim); Text(verbatim: store.money(v)).font(Theme.mono(15, .bold)).foregroundStyle(Theme.ink) }
    }
}
