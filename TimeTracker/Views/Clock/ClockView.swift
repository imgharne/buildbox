import SwiftUI

struct ClockView: View {
    @EnvironmentObject var store: TimeStore
    @State private var editing: Entry?
    @State private var adding = false
    @State private var newProject = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TimeCard()
                    projectPicker
                    todayCard
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Time clock")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel(Text("Add entry"))
            }
            .sheet(item: $editing) { EntryEditor(entry: $0) }
            .sheet(isPresented: $adding) {
                if let p = store.activeProjects.first {
                    EntryEditor(entry: Entry(projectID: p.id, start: Date().addingTimeInterval(-3600), end: Date()), isNew: true)
                } else { ProjectEditor(project: nil) }
            }
            .sheet(isPresented: $newProject) { ProjectEditor(project: nil) }
        }
    }

    private var projectPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Stamp(text: "Punch in to")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(store.activeProjects) { p in
                    let on = store.running?.projectID == p.id
                    Button { on ? store.stop() : store.start(p) } label: {
                        HStack(spacing: 8) {
                            Rectangle().fill(Theme.projectColors[p.color % Theme.projectColors.count]).frame(width: 6)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name).font(.subheadline.weight(.bold)).lineLimit(1).foregroundStyle(Theme.ink)
                                Text(store.client(p.clientID)?.name ?? L("No client")).font(.caption2).lineLimit(1).foregroundStyle(Theme.ink.opacity(0.6))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: on ? "stop.fill" : "play.fill").font(.caption).foregroundStyle(on ? Theme.primary : Theme.ink)
                        }
                        .padding(.vertical, 10).padding(.trailing, 10)
                        .background(on ? Theme.primary.opacity(0.12) : Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
                        .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(on ? Theme.primary : Theme.ink.opacity(0.25), lineWidth: on ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
                Button { newProject = true } label: {
                    Label("New project", systemImage: "plus").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(Theme.ink.opacity(0.7))
                        .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])).foregroundStyle(Theme.ink.opacity(0.4)))
                }.buttonStyle(.plain)
            }
        }
    }

    private var todayCard: some View {
        let start = Calendar.current.startOfDay(for: Date())
        let today = store.entries(in: start...Date().addingTimeInterval(86400))
        return TimelineView(.periodic(from: .now, by: 1)) { ctx in
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Stamp(text: "Today")
                    Spacer()
                    Text(hm(today.reduce(0) { $0 + store.billed($1, now: ctx.date) })).font(Theme.digits(15)).foregroundStyle(Theme.ink)
                    Text(store.money(today.reduce(0) { $0 + store.earnings($1, now: ctx.date) })).font(Theme.digits(15)).foregroundStyle(Theme.primary)
                }
                if today.isEmpty {
                    Text("No time logged yet today. Tap a project to punch in.").font(.footnote).foregroundStyle(Theme.ink.opacity(0.6))
                }
                ForEach(today) { e in
                    Button { editing = e } label: { EntryRow(entry: e, now: ctx.date) }.buttonStyle(.plain)
                    if e.id != today.last?.id { Divider().overlay(Theme.ink.opacity(0.15)) }
                }
            }
            .punchCard()
        }
    }
}

/// The big time card at the top: running project + elapsed time, punch in/out.
struct TimeCard: View {
    @EnvironmentObject var store: TimeStore
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let r = store.running
            let p = r.flatMap { store.project($0.projectID) }
            VStack(spacing: 10) {
                HStack {
                    Stamp(text: r == nil ? "Off the clock" : "On the clock", color: r == nil ? Theme.ink.opacity(0.6) : Theme.primary)
                    Spacer()
                    Text(ctx.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated)).font(Theme.digits(12)).foregroundStyle(Theme.ink.opacity(0.6))
                }
                Text(hms(r?.duration(now: ctx.date) ?? 0))
                    .font(Theme.digits(58)).minimumScaleFactor(0.5).lineLimit(1)
                    .foregroundStyle(r == nil ? Theme.ink.opacity(0.35) : Theme.ink)
                    .contentTransition(.numericText())
                Text(p?.name ?? L("Pick a project below to start")).font(.headline).foregroundStyle(Theme.ink.opacity(r == nil ? 0.5 : 1))
                if let r, let p, p.rate > 0 {
                    Text(String(format: L("%@ earned so far"), store.money(store.earnings(r, now: ctx.date)))).font(.subheadline).foregroundStyle(Theme.primary)
                }
                if r != nil {
                    ThemedButton(title: "Punch out", icon: "stop.fill", color: Theme.ink) { withAnimation { store.stop() } }.padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .punchCard()
        }
    }
}

struct EntryRow: View {
    @EnvironmentObject var store: TimeStore
    let entry: Entry
    var now = Date()
    var body: some View {
        let p = store.project(entry.projectID)
        HStack(spacing: 10) {
            Circle().fill(Theme.projectColors[(p?.color ?? 0) % Theme.projectColors.count]).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(p?.name ?? "—").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                HStack(spacing: 4) {
                    Text(entry.start, format: .dateTime.hour().minute())
                    Text("–")
                    if let e = entry.end { Text(e, format: .dateTime.hour().minute()) } else { Text("now").foregroundStyle(Theme.primary) }
                    if !entry.note.isEmpty { Text("· \(entry.note)").lineLimit(1) }
                }
                .font(.caption).foregroundStyle(Theme.ink.opacity(0.6))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(hm(store.billed(entry, now: now))).font(Theme.digits(15)).foregroundStyle(Theme.ink)
                if entry.billable, (p?.rate ?? 0) > 0 { Text(store.money(store.earnings(entry, now: now))).font(.caption2).foregroundStyle(Theme.ink.opacity(0.6)) }
            }
        }
        .contentShape(Rectangle())
    }
}

struct EntryEditor: View {
    @EnvironmentObject var store: TimeStore
    @Environment(\.dismiss) private var dismiss
    @State var entry: Entry
    var isNew = false
    @State private var stillRunning = false

    var body: some View {
        NavigationStack {
            Form {
                Picker("Project", selection: $entry.projectID) {
                    ForEach(store.activeProjects) { Text($0.name).tag($0.id) }
                }
                DatePicker("Start", selection: $entry.start)
                if entry.end != nil {
                    DatePicker("End", selection: Binding(get: { entry.end ?? Date() }, set: { entry.end = $0 }), in: entry.start...)
                } else {
                    Label("Running", systemImage: "record.circle").foregroundStyle(Theme.primary)
                }
                Toggle("Billable", isOn: $entry.billable)
                TextField("Note", text: $entry.note, axis: .vertical)
                Section { LabeledContent("Duration", value: hm(store.billed(entry))) }
                if !isNew {
                    Section {
                        Button("Delete entry", role: .destructive) { store.entries.removeAll { $0.id == entry.id }; dismiss() }
                    }
                }
            }
            .navigationTitle(isNew ? "Add time" : "Edit time")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let i = store.entries.firstIndex(where: { $0.id == entry.id }) { store.entries[i] = entry } else { store.entries.append(entry) }
                        dismiss()
                    }
                }
            }
        }
    }
}
