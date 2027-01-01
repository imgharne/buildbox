import SwiftUI

struct ProjectsView: View {
    @EnvironmentObject var store: TimeStore
    @State private var editingProject: Project?
    @State private var editingClient: Client?
    @State private var newProject = false
    @State private var newClient = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.activeProjects) { p in
                        Button { editingProject = p } label: {
                            HStack {
                                Circle().fill(Theme.projectColors[p.color % Theme.projectColors.count]).frame(width: 12, height: 12)
                                VStack(alignment: .leading) {
                                    Text(p.name).foregroundStyle(Theme.ink)
                                    Text(store.client(p.clientID)?.name ?? L("No client")).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(p.rate > 0 ? String(format: L("%@/h"), store.money(p.rate)) : L("Non-billable")).font(Theme.digits(13)).foregroundStyle(Theme.ink.opacity(0.7))
                            }
                        }
                    }
                    Button { newProject = true } label: { Label("New project", systemImage: "plus") }
                } header: { Stamp(text: "Projects") }
                Section {
                    ForEach(store.clients) { c in
                        Button { editingClient = c } label: {
                            VStack(alignment: .leading) {
                                Text(c.name).foregroundStyle(Theme.ink)
                                if !c.email.isEmpty { Text(c.email).font(.caption).foregroundStyle(.secondary) }
                            }
                        }
                    }
                    Button { newClient = true } label: { Label("New client", systemImage: "person.badge.plus") }
                } header: { Stamp(text: "Clients") }
            }
            .scrollContentBackground(.hidden).background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Projects")
            .sheet(item: $editingProject) { ProjectEditor(project: $0) }
            .sheet(isPresented: $newProject) { ProjectEditor(project: nil) }
            .sheet(item: $editingClient) { ClientEditor(client: $0) }
            .sheet(isPresented: $newClient) { ClientEditor(client: nil) }
        }
    }
}

struct ProjectEditor: View {
    @EnvironmentObject var store: TimeStore
    @Environment(\.dismiss) private var dismiss
    let project: Project?
    @State private var p = Project(name: "", clientID: nil, rate: 50, color: 0)

    var body: some View {
        NavigationStack {
            Form {
                TextField("Project name", text: $p.name)
                Picker("Client", selection: $p.clientID) {
                    Text("No client").tag(UUID?.none)
                    ForEach(store.clients) { Text($0.name).tag(Optional($0.id)) }
                }
                HStack {
                    Text("Hourly rate")
                    Spacer()
                    TextField("0", value: $p.rate, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100)
                    Text(store.profile.currency).foregroundStyle(.secondary)
                }
                Section("Color") {
                    HStack {
                        ForEach(Theme.projectColors.indices, id: \.self) { i in
                            Circle().fill(Theme.projectColors[i]).frame(width: 28, height: 28)
                                .overlay(Circle().stroke(Theme.ink, lineWidth: p.color == i ? 3 : 0).padding(-3))
                                .onTapGesture { p.color = i }
                        }
                    }
                }
                if project != nil {
                    Section { Button("Archive project", role: .destructive) { p.archived = true; save() } }
                }
            }
            .navigationTitle(project == nil ? "New project" : "Edit project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(p.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
            .onAppear { if let project { p = project } else { p.color = store.projects.count % Theme.projectColors.count } }
        }
    }
    private func save() {
        if let i = store.projects.firstIndex(where: { $0.id == p.id }) { store.projects[i] = p } else { store.projects.append(p) }
        dismiss()
    }
}

struct ClientEditor: View {
    @EnvironmentObject var store: TimeStore
    @Environment(\.dismiss) private var dismiss
    let client: Client?
    @State private var c = Client(name: "")
    var body: some View {
        NavigationStack {
            Form {
                TextField("Client name", text: $c.name)
                TextField("Billing email", text: $c.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("Address", text: $c.address, axis: .vertical)
                if client != nil {
                    Section { Button("Delete client", role: .destructive) { store.clients.removeAll { $0.id == c.id }; dismiss() } }
                }
            }
            .navigationTitle(client == nil ? "New client" : "Edit client")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let i = store.clients.firstIndex(where: { $0.id == c.id }) { store.clients[i] = c } else { store.clients.append(c) }
                        dismiss()
                    }.disabled(c.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { if let client { c = client } }
        }
    }
}
