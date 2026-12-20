import SwiftUI
import PDFKit

struct FamilySettingsView: View {
    @EnvironmentObject var store: CustodyStore
    @State private var newChild = ""
    private let currencies = ["USD", "CAD", "EUR", "GBP", "AUD", "NZD", "CHF", "SEK", "NOK", "DKK", "PLN", "UAH", "RUB", "KZT", "CNY", "AED", "SAR", "MXN", "BRL", "ZAR", "INR", "JPY"]
    var body: some View {
        Form {
            Section("Parents") {
                HStack { ParentDot(parent: 0); TextField("Your name", text: $store.data.family.me) }
                HStack { ParentDot(parent: 1); TextField("Co-parent's name", text: $store.data.family.other) }
            }
            Section("Children") {
                ForEach(store.data.family.children, id: \.self) { Text(verbatim: $0) }
                    .onDelete { store.data.family.children.remove(atOffsets: $0) }
                HStack {
                    TextField("Add a child", text: $newChild)
                    Button("Add") { store.data.family.children.append(newChild.trimmingCharacters(in: .whitespaces)); newChild = "" }
                        .disabled(newChild.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section {
                Picker("Pattern", selection: $store.data.family.pattern) { ForEach(Pattern.allCases) { Text($0.title).tag($0) } }
                DatePicker("Cycle starts", selection: $store.data.family.start, displayedComponents: .date)
                TextField("Usual handoff time", text: $store.data.family.handoffTime)
                if store.data.family.pattern == .custom { CustomCycleEditor(cycle: $store.data.family.custom) }
            } header: { Text("Parenting plan") } footer: {
                Text(String(format: L("The cycle starts with %@ on the start date. Tap days on the calendar for swaps and holidays."), store.data.family.me))
            }
            Section("Currency") {
                Picker("Currency", selection: $store.data.family.currency) { ForEach(currencies, id: \.self) { Text($0).tag($0) } }
            }
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("Family")
    }
}

struct CustomCycleEditor: View {
    @Binding var cycle: [Int]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tap a day to change who has the children").font(.caption).foregroundStyle(Theme.dim)
            ForEach(0..<2, id: \.self) { w in
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { d in
                        let i = w * 7 + d
                        Button { if cycle.count == 14 { cycle[i] = 1 - cycle[i] } } label: {
                            RoundedRectangle(cornerRadius: 6).fill(cycle.count == 14 && cycle[i] == 1 ? Theme.parentB : Theme.parentA).frame(height: 32)
                                .overlay(Text(verbatim: "\(i + 1)").font(.caption.bold()).foregroundStyle(.white))
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
        .onAppear { if cycle.count != 14 { cycle = Array(repeating: 0, count: 14) } }
    }
}

// MARK: - Report

struct ReportView: View {
    @EnvironmentObject var store: CustodyStore
    @State private var from = Calendar.current.date(byAdding: .month, value: -3, to: Date())!
    @State private var to = Date()
    @State private var url: URL?
    var body: some View {
        Form {
            Section {
                DatePicker("From", selection: $from, displayedComponents: .date)
                DatePicker("To", selection: $to, displayedComponents: .date)
            } footer: { Text("The report includes parenting time, every handoff, shared expenses with the balance and your journal for this period.") }
            Section {
                Button { url = ReportPDF.make(store: store, from: from, to: to) } label: { Label("Create PDF report", systemImage: "doc.richtext") }
            }
        }
        .scrollContentBackground(.hidden).background(Theme.bg)
        .navigationTitle("PDF report")
        .sheet(item: $url) { ShareSheet(items: [$0]) }
    }
}

struct ReportPreviewScreen: View {
    @EnvironmentObject var store: CustodyStore
    var body: some View {
        NavigationStack {
            Group {
                if let u = ReportPDF.make(store: store, from: Calendar.current.date(byAdding: .day, value: -30, to: Date())!, to: Date()) { PDFKitView(url: u) } else { Color.clear }
            }
            .navigationTitle("PDF report").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView { let v = PDFView(); v.autoScales = true; v.document = PDFDocument(url: url); v.backgroundColor = UIColor(Theme.bg); return v }
    func updateUIView(_ v: PDFView, context: Context) {}
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
extension URL: @retroactive Identifiable { public var id: String { absoluteString } }

enum ReportPDF {
    nonisolated static func draw(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: UIFont, _ c: UIColor = .black, w: CGFloat = 532) -> CGFloat {
        let a: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: c]
        let h = (s as NSString).boundingRect(with: CGSize(width: w, height: 2000), options: .usesLineFragmentOrigin, attributes: a, context: nil).height
        (s as NSString).draw(with: CGRect(x: x, y: y, width: w, height: h), options: .usesLineFragmentOrigin, attributes: a, context: nil)
        return ceil(h)
    }
    @MainActor
    static func make(store: CustodyStore, from: Date, to: Date) -> URL? {
        let cal = Calendar.current
        let start = cal.startOfDay(for: from), end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: to))!
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Custody-report-\(Int(Date().timeIntervalSince1970)).pdf")
        let navy = UIColor(Theme.ink), teal = UIColor(Theme.parentA), coral = UIColor(Theme.parentB), grey = UIColor.gray
        let f = { (s: CGFloat, w: UIFont.Weight) in UIFont.systemFont(ofSize: s, weight: w) }
        let serif = UIFont(descriptor: UIFont.systemFont(ofSize: 22, weight: .bold).fontDescriptor.withDesign(.serif)!, size: 22)
        let (a, b) = store.split(in: DateInterval(start: start, end: end))
        let hs = store.data.handoffs.filter { $0.date >= start && $0.date < end }.sorted { $0.date < $1.date }
        let ex = store.data.expenses.filter { $0.date >= start && $0.date < end }.sorted { $0.date < $1.date }
        let jr = store.data.journal.filter { $0.date >= start && $0.date < end }.sorted { $0.date < $1.date }
        let df = DateFormatter(); df.dateStyle = .medium; df.timeStyle = .short
        let dd = DateFormatter(); dd.dateStyle = .medium
        do {
            try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 612, height: 792)).writePDF(to: url) { ctx in
                var y: CGFloat = 0
                func page() { ctx.beginPage(); teal.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 306, height: 6)); coral.setFill(); UIRectFill(CGRect(x: 306, y: 0, width: 306, height: 6)); y = 40 }
                func need(_ h: CGFloat) { if y + h > 750 { page() } }
                func heading(_ t: String) { need(40); y += 10; y += draw(t, 40, y, f(13, .bold), navy) + 4; UIColor(white: 0.85, alpha: 1).setFill(); UIRectFill(CGRect(x: 40, y: y, width: 532, height: 0.7)); y += 8 }
                page()
                y += draw(L("Co-parenting record"), 40, y, serif, navy) + 4
                y += draw(String(format: L("%@ – %@"), dd.string(from: start), dd.string(from: to)), 40, y, f(10, .regular), grey) + 2
                y += draw(String(format: L("Parents: %@ and %@"), store.name(0), store.name(1)) + (store.data.family.children.isEmpty ? "" : "  ·  " + String(format: L("Children: %@"), store.data.family.children.joined(separator: ", "))), 40, y, f(10, .regular), navy) + 2
                y += draw(String(format: L("Plan: %@"), store.data.family.pattern.title), 40, y, f(10, .regular), navy) + 6

                heading(L("Parenting time"))
                let tot = max(1, a + b)
                y += draw(String(format: L("%@: %d days (%d%%)"), store.name(0), a, a * 100 / tot) + "      " + String(format: L("%@: %d days (%d%%)"), store.name(1), b, b * 100 / tot), 40, y, f(10, .regular), navy) + 4
                let ov = store.data.overrides.filter { $0.day >= start && $0.day < end }.sorted { $0.day < $1.day }
                for o in ov { need(14); y += draw("• " + dd.string(from: o.day) + " → " + store.name(o.parent) + (o.note.isEmpty ? "" : " (\(o.note))"), 48, y, f(9, .regular), navy, w: 520) + 2 }

                heading(String(format: L("Handoffs (%d)"), hs.count))
                for h in hs {
                    let st = h.status == .late ? String(format: L("%d min late"), h.minutesLate) : h.status.title
                    need(28)
                    y += draw(df.string(from: h.date) + "   " + String(format: L("To %@"), store.name(h.toParent)) + (h.location.isEmpty ? "" : " · " + h.location) + "   [" + st + "]", 40, y, f(9.5, .medium), navy) + 1
                    if !h.notes.isEmpty { y += draw(h.notes, 52, y, f(9, .regular), grey, w: 520) + 1 }
                    y += 4
                }

                heading(String(format: L("Shared expenses (%d)"), ex.count))
                for e in ex {
                    need(16)
                    let line = dd.string(from: e.date) + "  " + (e.title.isEmpty ? e.category.title : e.title) + " (" + e.category.title + ")"
                    _ = draw(line, 40, y, f(9.5, .regular), navy, w: 300)
                    _ = draw(String(format: L("Paid by %@"), store.name(e.paidBy)), 350, y, f(9, .regular), grey, w: 110)
                    y += draw(store.money(e.amount) + (e.settled ? " ✓" : ""), 470, y, f(9.5, .semibold), navy, w: 100) + 4
                }
                let bal = store.balance
                need(20); y += 4
                y += draw(abs(bal) < 0.005 ? L("Open balance: even") : (bal > 0 ? String(format: L("Open balance: %@ owes %@ %@"), store.name(1), store.name(0), store.money(bal)) : String(format: L("Open balance: %@ owes %@ %@"), store.name(0), store.name(1), store.money(-bal))), 40, y, f(10, .bold), navy) + 4

                heading(String(format: L("Journal (%d)"), jr.count))
                for j in jr {
                    let h = draw(j.text, 52, -5000, f(9.5, .regular), navy, w: 520)
                    need(h + 20)
                    y += draw(df.string(from: j.date) + "  ·  " + j.tag.title, 40, y, f(9, .bold), j.tag == .incident ? UIColor(Theme.red) : grey) + 2
                    y += draw(j.text, 52, y, f(9.5, .regular), navy, w: 520) + 8
                }
                need(30); y += 14
                _ = draw(String(format: L("Generated with Custody Tracker on %@. Entries are the user's own records."), df.string(from: Date())), 40, y, f(8, .regular), grey)
            }
            return url
        } catch { return nil }
    }
}
