import SwiftUI

struct JobsView: View {
    @EnvironmentObject var store: ShopStore
    @State private var filter: JobStatus?
    @State private var editing: Job?
    @State private var search = ""

    private var list: [Job] {
        store.jobs.filter { j in
            (filter == nil || j.status == filter) &&
            (search.isEmpty || matches(j))
        }
        .sorted { $0.created > $1.created }
    }
    private func matches(_ j: Job) -> Bool {
        let q = search.lowercased()
        let c = store.customer(j.customerID)?.name.lowercased() ?? ""
        let v = store.vehicle(j.vehicleID)
        let vs = [v?.title, v?.plate, v?.vin].compactMap { $0 }.joined(separator: " ").lowercased()
        return c.contains(q) || vs.contains(q) || store.number(j).lowercased().contains(q)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Dashboard()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip(nil, L("All"))
                            ForEach(JobStatus.allCases) { s in chip(s, L(s.titleKey)) }
                        }
                    }
                    if list.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "car.side.fill").font(.system(size: 44)).foregroundStyle(Theme.dim)
                            Text("No repair orders yet").font(.headline).foregroundStyle(Theme.ink)
                            Text("Tap + to write your first estimate.").font(.subheadline).foregroundStyle(Theme.dim)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 50)
                    }
                    ForEach(list) { j in
                        Button { editing = j } label: { JobRow(job: j) }.buttonStyle(.plain)
                            .contextMenu { Button("Delete", role: .destructive) { store.delete(j) } }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Repair orders")
            .searchable(text: $search, prompt: Text("Customer, vehicle, plate, VIN"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { editing = store.newJob() } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                        .accessibilityLabel(Text("New repair order"))
                }
            }
            .fullScreenCover(item: $editing) { j in JobEditor(job: j) }
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("-openJob"), editing == nil { editing = store.jobs.first }
            }
        }
    }

    private func chip(_ s: JobStatus?, _ t: String) -> some View {
        Button { filter = s } label: {
            Text(verbatim: t).font(.system(size: 13, weight: .bold).width(.condensed)).textCase(.uppercase)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .foregroundStyle(filter == s ? Color.black : Theme.ink)
                .background(filter == s ? (s?.color ?? Theme.ink) : Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.chrome))
        }.buttonStyle(.plain)
    }
}

struct Dashboard: View {
    @EnvironmentObject var store: ShopStore
    var body: some View {
        HStack(spacing: 10) {
            tile("Unpaid", store.money(store.unpaid), Theme.primary)
            tile("This month", store.money(store.revenue(inMonthOf: Date())), Theme.green)
            tile("Open jobs", "\(store.openCount)", Theme.amber)
        }
    }
    private func tile(_ l: LocalizedStringKey, _ v: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Rectangle().fill(c).frame(width: 22, height: 3)
            Text(verbatim: v).font(Theme.mono(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(l).font(.caption2.weight(.bold)).textCase(.uppercase).foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .drawer(handle: false)
    }
}

struct JobRow: View {
    @EnvironmentObject var store: ShopStore
    let job: Job
    var body: some View {
        let t = store.totals(job)
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(verbatim: store.number(job)).font(Theme.mono(12, .bold)).foregroundStyle(Theme.dim)
                    StatusTag(status: job.status)
                }
                Text(verbatim: store.customer(job.customerID)?.name ?? L("No customer")).font(.headline).foregroundStyle(Theme.ink)
                Text(verbatim: store.vehicle(job.vehicleID)?.title ?? L("No vehicle")).font(.subheadline).foregroundStyle(Theme.dim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Text(verbatim: store.money(t.total)).font(Theme.mono(17, .bold)).foregroundStyle(Theme.ink)
                if job.status == .invoiced && t.balance > 0 {
                    Text(String(format: L("%@ due"), store.money(t.balance))).font(.caption.bold()).foregroundStyle(Theme.primary)
                } else {
                    Text(job.created, format: .dateTime.month(.abbreviated).day()).font(.caption).foregroundStyle(Theme.dim)
                }
            }
        }
        .drawer()
    }
}
