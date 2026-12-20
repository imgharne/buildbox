import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var store: CustodyStore
    @State private var month = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
    @State private var picked: Date?
    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    todayCard
                    monthCard
                    yearCard
                }
                .padding(16).padding(.top, 6)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Calendar")
            .sheet(item: Binding(get: { picked.map { DayBox(date: $0) } }, set: { picked = $0?.date })) { b in DaySheet(day: b.date) }
        }
    }

    private var todayCard: some View {
        let p = store.parent(on: Date())
        return VStack(alignment: .leading, spacing: 10) {
            Text("Today").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Theme.dim)
            HStack(spacing: 10) {
                ParentDot(parent: p, size: 14)
                Text(String(format: L("With %@"), store.name(p))).font(Theme.display(30)).foregroundStyle(Theme.ink)
            }
            if !store.data.family.children.isEmpty {
                Text(store.data.family.children.joined(separator: " · ")).font(.subheadline).foregroundStyle(Theme.dim)
            }
            if let (d, np) = store.nextChange() {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.left.arrow.right").foregroundStyle(store.color(np))
                    Text(String(format: L("Next handoff: %@ at %@ → %@"), d.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()), store.data.family.handoffTime, store.name(np)))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                }
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(store.color(np).opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).paper()
    }

    private var monthCard: some View {
        VStack(spacing: 12) {
            HStack {
                Button { month = cal.date(byAdding: .month, value: -1, to: month)! } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year())).font(Theme.display(20)).foregroundStyle(Theme.ink)
                Spacer()
                Button { month = cal.date(byAdding: .month, value: 1, to: month)! } label: { Image(systemName: "chevron.right") }
            }
            .font(.headline).foregroundStyle(Theme.ink)
            let syms = cal.veryShortStandaloneWeekdaySymbols
            let first = cal.firstWeekday - 1
            HStack { ForEach(0..<7, id: \.self) { i in Text(syms[(i + first) % 7]).font(.caption2.bold()).foregroundStyle(Theme.dim).frame(maxWidth: .infinity) } }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, d in
                    if let d { dayCell(d) } else { Color.clear.frame(height: 42) }
                }
            }
            HStack(spacing: 16) {
                legend(0); legend(1)
                HStack(spacing: 5) { Image(systemName: "arrow.left.arrow.right").font(.caption2); Text("Swap") }.font(.caption).foregroundStyle(Theme.dim)
            }
        }
        .paper(tilt: 5)
    }
    private func legend(_ p: Int) -> some View {
        HStack(spacing: 5) { ParentDot(parent: p); Text(verbatim: store.name(p)) }.font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
    }
    private var days: [Date?] {
        let range = cal.range(of: .day, in: .month, for: month)!
        let lead = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + range.map { cal.date(byAdding: .day, value: $0 - 1, to: month)! }
    }
    private func dayCell(_ d: Date) -> some View {
        let p = store.parent(on: d)
        let isToday = cal.isDateInToday(d)
        let swapped = store.override(on: d) != nil
        let change = store.parent(on: cal.date(byAdding: .day, value: -1, to: d)!) != p
        return Button { picked = d } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 8).fill(store.color(p).opacity(isToday ? 1 : 0.85))
                Text(verbatim: "\(cal.component(.day, from: d))").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if swapped { Image(systemName: "arrow.left.arrow.right").font(.system(size: 8, weight: .black)).foregroundStyle(.white).padding(4) }
                if change { Rectangle().fill(Color.white.opacity(0.9)).frame(width: 3).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6) }
            }
            .frame(height: 42)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.ink, lineWidth: isToday ? 2.5 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(d.formatted(date: .complete, time: .omitted)), \(store.name(p))"))
    }

    private var yearCard: some View {
        let (a, b) = store.split(in: store.thisYear)
        let total = max(1, a + b)
        return VStack(alignment: .leading, spacing: 10) {
            Text(String(format: L("Parenting time in %@"), Date().formatted(.dateTime.year()))).font(Theme.display(18)).foregroundStyle(Theme.ink)
            GeometryReader { g in
                HStack(spacing: 2) {
                    Rectangle().fill(Theme.parentA).frame(width: g.size.width * CGFloat(a) / CGFloat(total))
                    Rectangle().fill(Theme.parentB)
                }.clipShape(Capsule())
            }.frame(height: 14)
            HStack {
                Text(String(format: L("%@: %d days (%d%%)"), store.name(0), a, a * 100 / total))
                Spacer()
                Text(String(format: L("%@: %d days (%d%%)"), store.name(1), b, b * 100 / total))
            }.font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
        }
        .paper(tilt: -4)
    }
}

struct DayBox: Identifiable { let date: Date; var id: Date { date } }

struct DaySheet: View {
    @EnvironmentObject var store: CustodyStore
    @Environment(\.dismiss) private var dismiss
    let day: Date
    @State private var parent = 0
    @State private var note = ""
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Children are with", selection: $parent) {
                        Text(verbatim: store.name(0)).tag(0); Text(verbatim: store.name(1)).tag(1)
                    }.pickerStyle(.segmented)
                    TextField("Reason (holiday, swap, trip…)", text: $note)
                } footer: {
                    Text(String(format: L("Plan says: %@"), store.name(store.scheduled(on: day))))
                }
                if store.override(on: day) != nil {
                    Button("Back to the regular plan", role: .destructive) { store.setOverride(day, parent: nil); dismiss() }
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(Text(day.formatted(.dateTime.weekday(.wide).month().day())))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.setOverride(day, parent: parent, note: note); dismiss() }.bold() }
            }
            .onAppear { parent = store.parent(on: day); note = store.override(on: day)?.note ?? "" }
        }
        .presentationDetents([.medium])
    }
}
