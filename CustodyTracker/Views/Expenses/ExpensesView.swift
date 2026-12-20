import SwiftUI

struct ExpensesView: View {
    @EnvironmentObject var store: CustodyStore
    @State private var editing: Expense?
    @State private var showSettled = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    balanceCard
                    let open = store.data.expenses.filter { !$0.settled }.sorted { $0.date > $1.date }
                    let done = store.data.expenses.filter { $0.settled }.sorted { $0.date > $1.date }
                    if store.data.expenses.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "receipt").font(.system(size: 40)).foregroundStyle(Theme.dim)
                            Text("No shared expenses yet").font(.headline)
                            Text("Add medical bills, school fees and activities. The split is calculated for you.").font(.subheadline).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                        }.foregroundStyle(Theme.ink).padding(.vertical, 40)
                    }
                    ForEach(open) { row($0) }
                    if !done.isEmpty {
                        Button { withAnimation { showSettled.toggle() } } label: {
                            HStack { Text(String(format: L("Settled (%d)"), done.count)).font(.subheadline.bold()); Spacer(); Image(systemName: showSettled ? "chevron.up" : "chevron.down") }
                                .foregroundStyle(Theme.dim)
                        }
                        if showSettled { ForEach(done) { row($0).opacity(0.6) } }
                    }
                }
                .padding(16).padding(.top, 6)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Expenses")
            .toolbar { Button { editing = Expense() } label: { Image(systemName: "plus.circle.fill").font(.title3) }.accessibilityLabel(Text("Add expense")) }
            .sheet(item: $editing) { ExpenseEditor(e: $0) }
        }
    }

    private var balanceCard: some View {
        let b = store.balance
        return VStack(alignment: .leading, spacing: 8) {
            Text("Balance").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Theme.dim)
            if abs(b) < 0.005 {
                Text("You're even").font(Theme.display(30)).foregroundStyle(Theme.ink)
            } else {
                Text(verbatim: store.money(abs(b))).font(Theme.display(40)).foregroundStyle(b > 0 ? Theme.parentA : Theme.parentB)
                Text(b > 0 ? String(format: L("%@ owes you"), store.name(1)) : String(format: L("You owe %@"), store.name(1)))
                    .font(.headline).foregroundStyle(Theme.ink)
            }
            let year = store.data.expenses.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .year) }.reduce(0) { $0 + $1.amount }
            Text(String(format: L("%@ in shared costs this year"), store.money(year))).font(.caption).foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity, alignment: .leading).paper()
    }

    private func row(_ e: Expense) -> some View {
        Button { editing = e } label: {
            HStack(spacing: 12) {
                Image(systemName: e.category.icon).font(.headline).foregroundStyle(.white).frame(width: 38, height: 38).background(store.color(e.paidBy)).clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(e.title.isEmpty ? e.category.title : e.title).font(.subheadline.bold()).lineLimit(1)
                    Text(String(format: L("Paid by %@ · %@"), store.name(e.paidBy), e.date.formatted(.dateTime.month(.abbreviated).day()))).font(.caption).foregroundStyle(Theme.dim)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(verbatim: store.money(e.amount)).font(.system(.body, design: .rounded).bold())
                    if !e.settled { Text(String(format: L("%@ owed"), store.money(e.owedToPayer))).font(.caption2).foregroundStyle(Theme.dim) }
                }
            }
            .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain).paper(tape: false)
        .contextMenu {
            Button(e.settled ? "Mark as open" : "Mark as settled") { var x = e; x.settled.toggle(); store.upsert(x) }
            Button("Delete", role: .destructive) { store.data.expenses.removeAll { $0.id == e.id } }
        }
    }
}

struct ExpenseEditor: View {
    @EnvironmentObject var store: CustodyStore
    @Environment(\.dismiss) private var dismiss
    @State var e: Expense
    var body: some View {
        NavigationStack {
            Form {
                TextField("What was it for?", text: $e.title)
                Picker("Category", selection: $e.category) { ForEach(ExpenseCategory.allCases) { Label($0.title, systemImage: $0.icon).tag($0) } }
                HStack { Text("Amount"); Spacer(); TextField("0", value: $e.amount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 120) }
                DatePicker("Date", selection: $e.date, displayedComponents: .date)
                Picker("Paid by", selection: $e.paidBy) { Text(verbatim: store.name(0)).tag(0); Text(verbatim: store.name(1)).tag(1) }.pickerStyle(.segmented)
                Section {
                    Stepper(value: $e.myShare, in: 0...100, step: 5) { Text(String(format: L("%@ %d%% · %@ %d%%"), store.name(0), Int(e.myShare), store.name(1), 100 - Int(e.myShare))) }
                    Toggle("Settled", isOn: $e.settled)
                } header: { Text("Split") } footer: {
                    Text(String(format: L("%@ owes %@ %@."), store.name(1 - e.paidBy), store.name(e.paidBy), store.money(e.owedToPayer)))
                }
                Section("Note") { TextField("Receipt number, details…", text: $e.note, axis: .vertical) }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Expense").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(e); dismiss() }.bold().disabled(e.amount <= 0) }
            }
        }
    }
}
