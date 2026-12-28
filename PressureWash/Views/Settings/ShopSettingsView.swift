import SwiftUI
import PhotosUI

struct ShopSettingsView: View {
    @EnvironmentObject var store: ShopStore
    @State private var logoItem: PhotosPickerItem?
    private let currencies = ["USD", "CAD", "EUR", "GBP", "AUD", "NZD", "MXN", "CHF", "SEK", "NOK", "DKK", "PLN", "UAH", "RUB", "KZT", "CNY", "AED", "SAR", "INR", "ZAR", "BRL", "JPY"]
    var body: some View {
        Form {
            Section("Business") {
                HStack {
                    if let d = store.shop.logo, let img = UIImage(data: d) {
                        Image(uiImage: img).resizable().scaledToFit().frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 6))
                    } else {
                        RoundedRectangle(cornerRadius: 6).fill(Theme.drawer).frame(width: 56, height: 56).overlay(Image(systemName: "photo").foregroundStyle(Theme.dim))
                    }
                    PhotosPicker(selection: $logoItem, matching: .images) { Text(store.shop.logo == nil ? "Add logo" : "Change logo") }
                    if store.shop.logo != nil { Spacer(); Button("Remove", role: .destructive) { store.shop.logo = nil } }
                }
                TextField("Business name", text: $store.shop.name)
                TextField("Address", text: $store.shop.address, axis: .vertical)
                TextField("Phone", text: $store.shop.phone).keyboardType(.phonePad)
                TextField("Email", text: $store.shop.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("License / insurance", text: $store.shop.license)
            }
            Section("Rates") {
                num("Default price per sq ft", $store.shop.laborRate)
                Picker("Currency", selection: $store.shop.currency) { ForEach(currencies, id: \.self) { Text($0).tag($0) } }
            }
            Section {
                num("Materials tax %", $store.shop.partsTax)
                num("Service tax %", $store.shop.laborTax)
                num("Fuel & chemicals % of services", $store.shop.suppliesPercent)
                num("Fuel & chemicals maximum", $store.shop.suppliesCap)
            } header: { Text("Taxes & shop supplies") } footer: { Text("Set a value to 0 to turn it off. Only lines marked taxable are taxed.") }
            Section("Numbering") {
                TextField("Prefix", text: $store.shop.prefix)
                Stepper(value: $store.shop.nextNumber, in: 1...999_999) { Text(String(format: L("Next number: %@"), store.shop.prefix + String(store.shop.nextNumber))) }
            }
            Section("Terms & warranty (printed on PDF)") {
                TextField("Terms", text: $store.shop.terms, axis: .vertical).lineLimit(3...8)
            }
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("Business profile")
        .onChange(of: logoItem) { _, item in
            Task {
                guard let d = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: d) else { return }
                let s = min(1, 600 / max(img.size.width, img.size.height))
                let r = UIGraphicsImageRenderer(size: CGSize(width: img.size.width * s, height: img.size.height * s))
                let out = r.image { _ in img.draw(in: CGRect(origin: .zero, size: r.format.bounds.size)) }
                store.shop.logo = out.pngData()
            }
        }
    }
    private func num(_ l: LocalizedStringKey, _ b: Binding<Double>) -> some View {
        HStack { Text(l); Spacer(); TextField("0", value: b, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100).font(Theme.mono(15)) }
    }
}

struct PresetsView: View {
    @EnvironmentObject var store: ShopStore
    @State private var editing: Preset?
    var body: some View {
        List {
            Section {
                ForEach(store.presets) { p in
                    Button { editing = p } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: p.title).foregroundStyle(Theme.ink)
                            Text(String(format: L("%d lines"), p.items.count)).font(.caption).foregroundStyle(Theme.dim)
                        }
                    }
                }
                .onDelete { store.presets.remove(atOffsets: $0) }
            } footer: { Text("Quick-add jobs fill a job with their labor and parts in one tap. Labor uses your current rate.") }
            .listRowBackground(Theme.card)
            Button { editing = Preset(title: "", items: []) } label: { Label("New quick-add job", systemImage: "plus") }.listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("Quick-add jobs")
        .sheet(item: $editing) { p in PresetEditor(preset: p) }
    }
}

struct PresetEditor: View {
    @EnvironmentObject var store: ShopStore
    @Environment(\.dismiss) private var dismiss
    @State var preset: Preset
    @State private var item: LineItem?
    var body: some View {
        NavigationStack {
            Form {
                TextField("Name (e.g. Front brakes)", text: $preset.title)
                Section("Lines") {
                    ForEach(preset.items) { it in
                        Button { item = it } label: {
                            HStack { Image(systemName: it.kind.icon).foregroundStyle(Theme.dim); Text(verbatim: it.title).foregroundStyle(Theme.ink); Spacer(); Text(verbatim: store.money(it.total)).font(Theme.mono(13)).foregroundStyle(Theme.dim) }
                        }
                    }
                    .onDelete { preset.items.remove(atOffsets: $0) }
                    Button { item = LineItem(kind: .labor, unitPrice: store.shop.laborRate) } label: { Label("Add line", systemImage: "plus") }
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Quick-add job").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let i = store.presets.firstIndex(where: { $0.id == preset.id }) { store.presets[i] = preset } else { store.presets.append(preset) }
                        dismiss()
                    }.bold().disabled(preset.title.isEmpty)
                }
            }
            .sheet(item: $item) { it in
                LineItemEditor(item: it) { u in
                    if let i = preset.items.firstIndex(where: { $0.id == u.id }) { preset.items[i] = u } else { preset.items.append(u) }
                } onDelete: { preset.items.removeAll { $0.id == it.id } }
            }
        }
        .preferredColorScheme(.light)
    }
}
