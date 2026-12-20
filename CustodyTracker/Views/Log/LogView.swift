import SwiftUI

struct LogView: View {
    @EnvironmentObject var store: CustodyStore
    @State private var seg = 0
    @State private var handoff: Handoff?
    @State private var entry: JournalEntry?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("", selection: $seg) { Text("Handoffs").tag(0); Text("Journal").tag(1) }.pickerStyle(.segmented)
                    if seg == 0 { handoffs } else { journal }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Log")
            .toolbar {
                Button { if seg == 0 { handoff = Handoff(toParent: 1 - store.parent(on: Date())) } else { entry = JournalEntry() } } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                    .accessibilityLabel(Text(seg == 0 ? "Log handoff" : "New journal entry"))
            }
            .sheet(item: $handoff) { HandoffEditor(h: $0) }
            .sheet(item: $entry) { JournalEditor(e: $0) }
        }
    }

    private var handoffs: some View {
        let list = store.data.handoffs.sorted { $0.date > $1.date }
        let late = list.filter { $0.status == .late || $0.status == .missed }.count
        return VStack(spacing: 14) {
            if !list.isEmpty {
                HStack {
                    stat("\(list.count)", "Handoffs"); stat("\(list.filter { $0.status == .onTime }.count)", "On time"); stat("\(late)", "Late / no-show")
                }.paper(tape: false)
            }
            if list.isEmpty { empty("No handoffs logged yet", "Tap + right after each exchange.") }
            ForEach(list) { h in
                Button { handoff = h } label: {
                    HStack(alignment: .top, spacing: 12) {
                        VStack { ParentDot(parent: h.toParent, size: 12); Rectangle().fill(Theme.line).frame(width: 2) }
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(h.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())).font(.subheadline.bold())
                                Spacer()
                                Text(h.status == .late ? String(format: L("%d min late"), h.minutesLate) : h.status.title).font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 3).background(h.status.color.opacity(0.16)).foregroundStyle(h.status.color).clipShape(Capsule())
                            }
                            Text(String(format: L("To %@"), store.name(h.toParent)) + (h.location.isEmpty ? "" : " · " + h.location)).font(.caption).foregroundStyle(Theme.dim)
                            if !h.notes.isEmpty { Text(h.notes).font(.footnote).foregroundStyle(Theme.ink).lineLimit(3).multilineTextAlignment(.leading) }
                        }
                    }
                    .foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain).paper(tape: false)
                .contextMenu { Button("Delete", role: .destructive) { store.data.handoffs.removeAll { $0.id == h.id } } }
            }
        }
    }

    private var journal: some View {
        let list = store.data.journal.sorted { $0.date > $1.date }
        return VStack(spacing: 14) {
            if list.isEmpty { empty("Your journal is empty", "Write down agreements, messages and anything about the children, with the date.") }
            ForEach(list) { e in
                Button { entry = e } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(e.tag.title, systemImage: e.tag.icon).font(.caption.bold()).foregroundStyle(e.tag == .incident ? Theme.red : Theme.ink)
                            Spacer()
                            Text(e.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(Theme.dim)
                        }
                        Text(e.text).font(.body).foregroundStyle(Theme.ink).multilineTextAlignment(.leading).lineLimit(5)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain).paper(tape: false)
                .contextMenu { Button("Delete", role: .destructive) { store.data.journal.removeAll { $0.id == e.id } } }
            }
        }
    }

    private func stat(_ v: String, _ l: LocalizedStringKey) -> some View {
        VStack(spacing: 2) { Text(verbatim: v).font(Theme.display(24)); Text(l).font(.caption2.bold()).textCase(.uppercase).foregroundStyle(Theme.dim) }
            .frame(maxWidth: .infinity).foregroundStyle(Theme.ink)
    }
    private func empty(_ t: LocalizedStringKey, _ s: LocalizedStringKey) -> some View {
        VStack(spacing: 8) { Image(systemName: "pencil.and.list.clipboard").font(.system(size: 40)).foregroundStyle(Theme.dim); Text(t).font(.headline); Text(s).font(.subheadline).foregroundStyle(Theme.dim).multilineTextAlignment(.center) }
            .foregroundStyle(Theme.ink).padding(.vertical, 40)
    }
}

struct HandoffEditor: View {
    @EnvironmentObject var store: CustodyStore
    @Environment(\.dismiss) private var dismiss
    @State var h: Handoff
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Time", selection: $h.date)
                Picker("Children went to", selection: $h.toParent) { Text(verbatim: store.name(0)).tag(0); Text(verbatim: store.name(1)).tag(1) }
                TextField("Location", text: $h.location)
                Picker("How did it go?", selection: $h.status) { ForEach(HandoffStatus.allCases) { Text($0.title).tag($0) } }
                if h.status == .late { Stepper(value: $h.minutesLate, in: 0...600, step: 5) { Text(String(format: L("%d min late"), h.minutesLate)) } }
                Section("Notes") { TextField("What happened (facts only)", text: $h.notes, axis: .vertical).lineLimit(3...8) }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Handoff").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(h); dismiss() }.bold() }
            }
        }
    }
}

struct JournalEditor: View {
    @EnvironmentObject var store: CustodyStore
    @Environment(\.dismiss) private var dismiss
    @State var e: JournalEntry
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $e.date)
                Picker("Type", selection: $e.tag) { ForEach(JournalTag.allCases) { Label($0.title, systemImage: $0.icon).tag($0) } }
                Section { TextField("Write it down while it's fresh", text: $e.text, axis: .vertical).lineLimit(6...20) }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Journal").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(e); dismiss() }.bold().disabled(e.text.isEmpty) }
            }
        }
    }
}
