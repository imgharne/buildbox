import SwiftUI

struct CustomersView: View {
    @EnvironmentObject var store: ShopStore
    @State private var search = ""
    @State private var adding = false
    private var list: [Customer] {
        store.customers.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.phone.contains(search) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }
    var body: some View {
        NavigationStack {
            List {
                if list.isEmpty {
                    Text("No customers yet. Tap + to add one.").foregroundStyle(Theme.dim).listRowBackground(Theme.card)
                }
                ForEach(list) { c in
                    NavigationLink { CustomerDetail(customerID: c.id) } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: c.name).font(.headline).foregroundStyle(Theme.ink)
                            Text(verbatim: store.vehicles(of: c.id).map(\.title).joined(separator: " · ").ifEmpty(c.phone))
                                .font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                        }
                    }
                    .listRowBackground(Theme.card)
                }
                .onDelete { idx in idx.map { list[$0] }.forEach(store.delete) }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Customers")
            .searchable(text: $search)
            .toolbar { Button { adding = true } label: { Image(systemName: "plus.circle.fill") }.accessibilityLabel(Text("Add customer")) }
            .sheet(isPresented: $adding) { CustomerEditor(customer: Customer()) { store.upsert($0) } }
        }
    }
}

struct CustomerDetail: View {
    @EnvironmentObject var store: ShopStore
    let customerID: UUID
    @State private var editing = false
    @State private var vehicle: Vehicle?
    @State private var job: Job?
    var body: some View {
        if let c = store.customer(customerID) {
            List {
                Section {
                    if !c.phone.isEmpty, let u = URL(string: "tel:" + c.phone.filter { "0123456789+".contains($0) }) { Link(destination: u) { Label(c.phone, systemImage: "phone.fill") } }
                    if !c.email.isEmpty, let u = URL(string: "mailto:" + c.email) { Link(destination: u) { Label(c.email, systemImage: "envelope.fill") } }
                    if !c.address.isEmpty { Label(c.address, systemImage: "mappin.and.ellipse") }
                }.listRowBackground(Theme.card)
                Section("Properties") {
                    ForEach(store.vehicles(of: c.id)) { v in
                        Button { vehicle = v } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: v.title).foregroundStyle(Theme.ink)
                                Text(verbatim: [v.plate, v.vin].filter { !$0.isEmpty }.joined(separator: " · ")).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                            }
                        }
                    }
                    Button { vehicle = Vehicle(customerID: c.id) } label: { Label("Add property", systemImage: "plus") }
                }.listRowBackground(Theme.card)
                Section("Job history") {
                    let js = store.jobs(of: c.id).sorted { $0.created > $1.created }
                    if js.isEmpty { Text("No jobs yet").foregroundStyle(Theme.dim) }
                    ForEach(js) { j in
                        Button { job = j } label: {
                            HStack {
                                Text(verbatim: store.number(j)).font(Theme.mono(13)).foregroundStyle(Theme.dim)
                                StatusTag(status: j.status)
                                Spacer()
                                Text(verbatim: store.money(store.totals(j).total)).font(Theme.mono(14)).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    Button {
                        var j = store.newJob(); j.customerID = c.id; j.vehicleID = store.vehicles(of: c.id).first?.id; job = j
                    } label: { Label("New job", systemImage: "plus") }
                }.listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(Text(verbatim: c.name))
            .toolbar { Button("Edit") { editing = true } }
            .sheet(isPresented: $editing) { CustomerEditor(customer: c) { store.upsert($0) } }
            .sheet(item: $vehicle) { v in VehicleEditor(vehicle: v) { store.upsert($0) } }
            .fullScreenCover(item: $job) { j in JobEditor(job: j) }
        }
    }
}

struct CustomerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var customer: Customer
    let onSave: (Customer) -> Void
    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $customer.name).textContentType(.name)
                TextField("Phone", text: $customer.phone).keyboardType(.phonePad)
                TextField("Email", text: $customer.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("Address", text: $customer.address, axis: .vertical)
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Customer").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { onSave(customer); dismiss() }.bold().disabled(customer.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }
        .preferredColorScheme(.light)
    }
}

struct VehicleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var vehicle: Vehicle
    let onSave: (Vehicle) -> Void
    var body: some View {
        NavigationStack {
            Form {
                TextField("House size (sq ft)", text: $vehicle.year).keyboardType(.numberPad)
                TextField("Street address", text: $vehicle.make)
                TextField("Property type", text: $vehicle.model)
                TextField("Gate code / access", text: $vehicle.vin).textInputAutocapitalization(.characters).autocorrectionDisabled().font(Theme.mono(15))
                TextField("City", text: $vehicle.plate).textInputAutocapitalization(.characters).autocorrectionDisabled()
                TextField("Notes", text: $vehicle.color)
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Property").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { onSave(vehicle); dismiss() }.bold() }
            }
        }
        .preferredColorScheme(.light)
    }
}

/// Pick an existing customer (and vehicle) or add a new one.
struct CustomerPicker: View {
    @EnvironmentObject var store: ShopStore
    @Environment(\.dismiss) private var dismiss
    let onPick: (Customer, Vehicle?) -> Void
    @State private var search = ""
    @State private var adding = false
    var body: some View {
        NavigationStack {
            List {
                Button { adding = true } label: { Label("New customer", systemImage: "person.badge.plus") }.listRowBackground(Theme.card)
                ForEach(store.customers.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { c in
                    Section {
                        let vs = store.vehicles(of: c.id)
                        if vs.isEmpty {
                            Button { onPick(c, nil); dismiss() } label: { Text(verbatim: c.name).foregroundStyle(Theme.ink) }
                        }
                        ForEach(vs) { v in
                            Button { onPick(c, v); dismiss() } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: c.name).font(.headline).foregroundStyle(Theme.ink)
                                    Text(verbatim: v.title).font(.caption).foregroundStyle(Theme.dim)
                                }
                            }
                        }
                    }.listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .searchable(text: $search)
            .navigationTitle("Choose customer").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(isPresented: $adding) {
                NewCustomerFlow { c, v in store.upsert(c); if let v { store.upsert(v) }; onPick(c, v); dismiss() }
            }
        }
        .preferredColorScheme(.light)
    }
}

struct NewCustomerFlow: View {
    @Environment(\.dismiss) private var dismiss
    @State private var c = Customer()
    @State private var v = Vehicle(customerID: UUID())
    let onSave: (Customer, Vehicle?) -> Void
    var body: some View {
        NavigationStack {
            Form {
                Section("Customer") {
                    TextField("Name", text: $c.name)
                    TextField("Phone", text: $c.phone).keyboardType(.phonePad)
                    TextField("Email", text: $c.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                }
                Section("Property") {
                    TextField("House size (sq ft)", text: $v.year).keyboardType(.numberPad)
                    TextField("Street address", text: $v.make)
                    TextField("Property type", text: $v.model)
                    TextField("Gate code / access", text: $v.vin).textInputAutocapitalization(.characters).autocorrectionDisabled()
                    TextField("City", text: $v.plate).textInputAutocapitalization(.characters)
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("New customer").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        v.customerID = c.id
                        let hasV = !(v.make + v.model + v.year + v.vin + v.plate).isEmpty
                        onSave(c, hasV ? v : nil); dismiss()
                    }.bold().disabled(c.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .preferredColorScheme(.light)
    }
}
