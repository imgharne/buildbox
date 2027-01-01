import SwiftUI
import Charts

enum ReportRange: String, CaseIterable, Identifiable {
    case week, lastWeek, month, lastMonth
    var id: String { rawValue }
    var label: LocalizedStringKey {
        switch self { case .week: "This week"; case .lastWeek: "Last week"; case .month: "This month"; case .lastMonth: "Last month" }
    }
    var interval: ClosedRange<Date> {
        let cal = Calendar.current; let now = Date()
        switch self {
        case .week: let s = cal.dateInterval(of: .weekOfYear, for: now)!.start; return s...cal.date(byAdding: .day, value: 7, to: s)!
        case .lastWeek: let s = cal.date(byAdding: .day, value: -7, to: cal.dateInterval(of: .weekOfYear, for: now)!.start)!; return s...cal.date(byAdding: .day, value: 7, to: s)!
        case .month: let i = cal.dateInterval(of: .month, for: now)!; return i.start...i.end
        case .lastMonth: let i = cal.dateInterval(of: .month, for: cal.date(byAdding: .month, value: -1, to: now)!)!; return i.start...i.end
        }
    }
}

struct ReportsView: View {
    @EnvironmentObject var store: TimeStore
    @State private var range: ReportRange = .week
    @State private var shareURL: URL?
    @State private var invoiceFor: Client?
    @State private var pickInvoice = false

    var body: some View {
        let list = store.entries(in: range.interval).filter { !$0.isRunning }
        let total = list.reduce(0) { $0 + store.billed($1) }
        let billable = list.filter(\.billable).reduce(0) { $0 + store.billed($1) }
        let money = list.reduce(0) { $0 + store.earnings($1) }
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Range", selection: $range) { ForEach(ReportRange.allCases) { Text($0.label).tag($0) } }
                        .pickerStyle(.segmented)
                    HStack(spacing: 12) {
                        stat("Hours", hm(total))
                        stat("Billable", hm(billable))
                        stat("Earned", store.money(money), highlight: true)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Stamp(text: "Hours per day")
                        Chart(dailyRows(list)) { r in
                            BarMark(x: .value("Day", r.day, unit: .day), y: .value("Hours", r.hours))
                                .foregroundStyle(by: .value("Project", r.project))
                        }
                        .chartForegroundStyleScale(domain: store.projects.map(\.name), range: store.projects.map { Theme.projectColors[$0.color % Theme.projectColors.count] })
                        .chartLegend(position: .bottom, alignment: .leading)
                        .frame(height: 200)
                    }
                    .punchCard()
                    VStack(alignment: .leading, spacing: 10) {
                        Stamp(text: "By project")
                        ForEach(byProject(list), id: \.0.id) { p, t, m in
                            HStack {
                                Circle().fill(Theme.projectColors[p.color % Theme.projectColors.count]).frame(width: 10, height: 10)
                                Text(p.name).foregroundStyle(Theme.ink)
                                Spacer()
                                Text(hm(t)).font(Theme.digits(14)).foregroundStyle(Theme.ink)
                                Text(store.money(m)).font(Theme.digits(13)).foregroundStyle(Theme.ink.opacity(0.6)).frame(minWidth: 70, alignment: .trailing)
                            }
                        }
                        if list.isEmpty { Text("No time in this period.").font(.footnote).foregroundStyle(Theme.ink.opacity(0.6)) }
                    }
                    .punchCard()
                    VStack(spacing: 10) {
                        ThemedButton(title: "Create invoice", icon: "doc.text.fill") { pickInvoice = true }
                        HStack(spacing: 10) {
                            exportButton("Timesheet PDF", "doc.richtext") { ExportKit.timesheetPDF(store: store, entries: list, range: range.interval) }
                            exportButton("CSV", "tablecells") { ExportKit.csv(store: store, entries: list) }
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Reports")
            .sheet(item: $shareURL) { ShareSheet(items: [$0]) }
            .confirmationDialog("Invoice which client?", isPresented: $pickInvoice, titleVisibility: .visible) {
                ForEach(store.clients) { c in
                    Button(c.name) { shareURL = ExportKit.invoicePDF(store: store, client: c, entries: list.filter { e in store.project(e.projectID)?.clientID == c.id && e.billable }) }
                }
            }
        }
    }

    private func stat(_ t: LocalizedStringKey, _ v: String, highlight: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Stamp(text: t, color: Theme.ink.opacity(0.6))
            Text(v).font(Theme.digits(18)).minimumScaleFactor(0.6).lineLimit(1).foregroundStyle(highlight ? Theme.primary : Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading).themedCard()
    }
    private func exportButton(_ t: LocalizedStringKey, _ icon: String, make: @escaping () -> URL?) -> some View {
        Button { shareURL = make() } label: {
            Label(t, systemImage: icon).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 12)
                .foregroundStyle(Theme.ink).background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
                .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.ink, lineWidth: 1.2))
        }.buttonStyle(.plain)
    }

    struct DayRow: Identifiable { let id = UUID(); let day: Date; let project: String; let hours: Double }
    private func dailyRows(_ list: [Entry]) -> [DayRow] {
        var d: [String: DayRow] = [:]; let cal = Calendar.current
        for e in list {
            let day = cal.startOfDay(for: e.start); let name = store.project(e.projectID)?.name ?? "—"; let k = "\(day.timeIntervalSince1970)|\(name)"
            d[k] = DayRow(day: day, project: name, hours: (d[k]?.hours ?? 0) + store.billed(e) / 3600)
        }
        return Array(d.values)
    }
    private func byProject(_ list: [Entry]) -> [(Project, TimeInterval, Double)] {
        store.projects.compactMap { p in
            let es = list.filter { $0.projectID == p.id }; guard !es.isEmpty else { return nil }
            return (p, es.reduce(0) { $0 + store.billed($1) }, es.reduce(0) { $0 + store.earnings($1) })
        }.sorted { $0.1 > $1.1 }
    }
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

@MainActor
enum ExportKit {
    private static func tmp(_ name: String) -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(name) }

    static func csv(store: TimeStore, entries: [Entry]) -> URL? {
        var s = "Date,Start,End,Project,Client,Note,Hours,Billable,Rate,Amount\n"
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"; let tf = DateFormatter(); tf.dateFormat = "HH:mm"
        func q(_ x: String) -> String { "\"" + x.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        for e in entries.sorted(by: { $0.start < $1.start }) {
            let p = store.project(e.projectID)
            s += [df.string(from: e.start), tf.string(from: e.start), e.end.map { tf.string(from: $0) } ?? "", q(p?.name ?? ""), q(store.client(p?.clientID)?.name ?? ""), q(e.note),
                  hoursDecimal(store.billed(e)), e.billable ? "yes" : "no", String(format: "%.2f", p?.rate ?? 0), String(format: "%.2f", store.earnings(e))].joined(separator: ",") + "\n"
        }
        let u = tmp("Timesheet.csv"); try? s.data(using: .utf8)?.write(to: u); return u
    }

    private static func render(_ name: String, draw: (CGContext, CGRect) -> Void) -> URL? {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let u = tmp(name)
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in ctx.beginPage(); draw(ctx.cgContext, page) }
        try? data.write(to: u); return u
    }
    private static func text(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat = 10, bold: Bool = false, color: UIColor = .black, w: CGFloat = 500, right: Bool = false) {
        let p = NSMutableParagraphStyle(); p.alignment = right ? .right : .left
        (s as NSString).draw(in: CGRect(x: x, y: y, width: w, height: size * 3), withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular), .foregroundColor: color, .paragraphStyle: p])
    }

    static func timesheetPDF(store: TimeStore, entries: [Entry], range: ClosedRange<Date>) -> URL? {
        let df = DateFormatter(); df.dateStyle = .medium
        return render("Timesheet.pdf") { ctx, page in
            text(L("Timesheet"), 40, 40, size: 22, bold: true)
            text("\(store.profile.business.isEmpty ? store.profile.name : store.profile.business)", 40, 70, size: 11)
            text("\(df.string(from: range.lowerBound)) – \(df.string(from: range.upperBound.addingTimeInterval(-1)))", 40, 86, size: 11, color: .darkGray)
            var y: CGFloat = 120
            for (i, h) in [L("Date"), L("Project"), L("Note"), L("Hours")].enumerated() { text(h, [40, 120, 280, 500][i], y, bold: true, w: i == 3 ? 72 : 200, right: i == 3) }
            y += 18; ctx.setStrokeColor(UIColor.black.cgColor); ctx.stroke(CGRect(x: 40, y: y - 4, width: 532, height: 0.5))
            var total: TimeInterval = 0
            for e in entries.sorted(by: { $0.start < $1.start }) where y < 720 {
                let t = store.billed(e); total += t
                text(df.string(from: e.start), 40, y); text(store.project(e.projectID)?.name ?? "", 120, y, w: 150); text(e.note, 280, y, w: 210)
                text(hoursDecimal(t), 500, y, w: 72, right: true); y += 16
            }
            ctx.stroke(CGRect(x: 40, y: y + 2, width: 532, height: 0.5))
            text(L("Total hours"), 280, y + 8, bold: true); text(hoursDecimal(total), 500, y + 8, bold: true, w: 72, right: true)
        }
    }

    static func invoicePDF(store: TimeStore, client: Client, entries: [Entry]) -> URL? {
        let prof = store.profile; let number = "\(prof.invoicePrefix)\(String(format: "%04d", prof.nextInvoice))"
        let df = DateFormatter(); df.dateStyle = .medium
        var lines: [(String, Double, Double)] = []   // project, hours, rate
        for p in store.projects where p.clientID == client.id {
            let h = entries.filter { $0.projectID == p.id }.reduce(0) { $0 + store.billed($1) } / 3600
            if h > 0 { lines.append((p.name, h, p.rate)) }
        }
        let sub = lines.reduce(0) { $0 + $1.1 * $1.2 }; let tax = sub * prof.taxPercent / 100
        let url = render("Invoice \(number).pdf") { ctx, page in
            ctx.setFillColor(UIColor(red: 1, green: 0.353, blue: 0.122, alpha: 1).cgColor); ctx.fill(CGRect(x: 0, y: 0, width: 612, height: 8))
            text(L("INVOICE"), 40, 40, size: 26, bold: true)
            text(number, 40, 74, size: 12, color: .darkGray)
            text(prof.business.isEmpty ? prof.name : prof.business, 360, 40, size: 12, bold: true, w: 212, right: true)
            text([prof.email, prof.address].filter { !$0.isEmpty }.joined(separator: "\n"), 360, 58, size: 10, color: .darkGray, w: 212, right: true)
            text(L("Bill to"), 40, 120, size: 9, bold: true, color: .darkGray)
            text(client.name, 40, 134, size: 12, bold: true)
            text([client.email, client.address].filter { !$0.isEmpty }.joined(separator: "\n"), 40, 150, size: 10, color: .darkGray)
            text(L("Date") + ": " + df.string(from: Date()), 360, 120, size: 10, w: 212, right: true)
            var y: CGFloat = 210
            for (i, h) in [L("Description"), L("Hours"), L("Rate"), L("Amount")].enumerated() { text(h, [40, 330, 410, 490][i], y, bold: true, w: i == 0 ? 280 : 82, right: i > 0) }
            y += 18; ctx.stroke(CGRect(x: 40, y: y - 4, width: 532, height: 0.5))
            for l in lines {
                text(l.0, 40, y, w: 280); text(String(format: "%.2f", l.1), 330, y, w: 82, right: true)
                text(store.money(l.2), 410, y, w: 82, right: true); text(store.money(l.1 * l.2), 490, y, w: 82, right: true); y += 18
            }
            ctx.stroke(CGRect(x: 330, y: y + 4, width: 242, height: 0.5)); y += 12
            text(L("Subtotal"), 330, y, w: 160); text(store.money(sub), 490, y, w: 82, right: true); y += 16
            if tax > 0 { text(String(format: L("Tax %.1f%%"), prof.taxPercent), 330, y, w: 160); text(store.money(tax), 490, y, w: 82, right: true); y += 16 }
            text(L("Total due"), 330, y + 4, size: 13, bold: true, w: 160); text(store.money(sub + tax), 470, y + 4, size: 13, bold: true, w: 102, right: true)
            if !prof.paymentNote.isEmpty { text(prof.paymentNote, 40, 700, size: 10, color: .darkGray) }
        }
        store.profile.nextInvoice += 1
        return url
    }
}
