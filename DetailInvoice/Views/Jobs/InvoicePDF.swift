import SwiftUI
import UIKit
import PencilKit

/// Renders an estimate or invoice as a US Letter PDF.
enum InvoicePDF {
    nonisolated static func font(_ s: CGFloat, _ w: UIFont.Weight = .regular) -> UIFont { .systemFont(ofSize: s, weight: w) }
    nonisolated static func mono(_ s: CGFloat, _ w: UIFont.Weight = .regular) -> UIFont { .monospacedDigitSystemFont(ofSize: s, weight: w) }
    nonisolated static func draw(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: UIFont, _ c: UIColor = .black, w: CGFloat = 300, align: NSTextAlignment = .left) -> CGFloat {
        let p = NSMutableParagraphStyle(); p.alignment = align
        let a: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: c, .paragraphStyle: p]
        let h = (s as NSString).boundingRect(with: CGSize(width: w, height: 1000), options: .usesLineFragmentOrigin, attributes: a, context: nil).height
        (s as NSString).draw(with: CGRect(x: x, y: y, width: w, height: h), options: .usesLineFragmentOrigin, attributes: a, context: nil)
        return ceil(h)
    }
    @MainActor
    static func make(_ job: Job, store: ShopStore) -> URL? {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let isEstimate = [.estimate, .approved].contains(job.status)
        let title = isEstimate ? L("ESTIMATE") : L("INVOICE")
        let shop = store.shop
        let t = store.totals(job)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(title)-\(store.number(job)).pdf")
        let r = UIGraphicsPDFRenderer(bounds: page)
        let red = UIColor(red: 0.878, green: 0.196, blue: 0.176, alpha: 1)
        let grey = UIColor(white: 0.42, alpha: 1)
        do {
            try r.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = 40
                // header band
                red.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 612, height: 8))
                var x: CGFloat = 40
                if let d = shop.logo, let img = UIImage(data: d) {
                    let h: CGFloat = 54, w = min(140, h * img.size.width / max(1, img.size.height))
                    img.draw(in: CGRect(x: 40, y: y, width: w, height: h)); x = 40 + w + 14
                }
                _ = draw(shop.name.ifEmpty(L("Your business")), x, y, font(18, .bold), w: 300)
                var info = [shop.address, shop.phone, shop.email].filter { !$0.isEmpty }.joined(separator: "\n")
                if !shop.license.isEmpty { info += (info.isEmpty ? "" : "\n") + String(format: L("License %@"), shop.license) }
                _ = draw(info, x, y + 24, font(9.5), grey, w: 280)
                _ = draw(title, 372, y - 4, font(26, .heavy), red, w: 200, align: .right)
                _ = draw(store.number(job), 372, y + 28, mono(12, .semibold), w: 200, align: .right)
                _ = draw(job.created.formatted(date: .long, time: .omitted), 372, y + 46, font(9.5), grey, w: 200, align: .right)
                y += 92
                // customer + vehicle boxes
                UIColor(white: 0.96, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: 40, y: y, width: 262, height: 84), cornerRadius: 6).fill()
                UIBezierPath(roundedRect: CGRect(x: 310, y: y, width: 262, height: 84), cornerRadius: 6).fill()
                _ = draw(L("CUSTOMER"), 52, y + 8, font(8, .bold), grey)
                if let c = store.customer(job.customerID) {
                    _ = draw(c.name, 52, y + 22, font(11, .semibold), w: 240)
                    _ = draw([c.phone, c.email, c.address].filter { !$0.isEmpty }.joined(separator: "\n"), 52, y + 38, font(9), grey, w: 240)
                }
                _ = draw(L("VEHICLE"), 322, y + 8, font(8, .bold), grey)
                if let v = store.vehicle(job.vehicleID) {
                    _ = draw(v.title, 322, y + 22, font(11, .semibold), w: 240)
                    var lines: [String] = []
                    if !v.vin.isEmpty { lines.append("VIN " + v.vin) }
                    if !v.plate.isEmpty { lines.append(String(format: L("Plate %@"), v.plate)) }
                    if !job.mileageIn.isEmpty { lines.append(String(format: L("Mileage: %@"), job.mileageIn)) }
                    _ = draw(lines.joined(separator: "\n"), 322, y + 38, mono(8.5), grey, w: 240)
                }
                y += 96
                if !job.complaint.isEmpty {
                    y += draw(L("Customer requests") + ": " + job.complaint, 40, y, font(9.5), w: 532) + 8
                }
                // items table
                func header() {
                    UIColor(white: 0.12, alpha: 1).setFill(); UIRectFill(CGRect(x: 40, y: y, width: 532, height: 20))
                    _ = draw(L("DESCRIPTION"), 48, y + 5, font(8, .bold), .white, w: 260)
                    _ = draw(L("QTY"), 330, y + 5, font(8, .bold), .white, w: 70, align: .right)
                    _ = draw(L("PRICE"), 410, y + 5, font(8, .bold), .white, w: 70, align: .right)
                    _ = draw(L("AMOUNT"), 490, y + 5, font(8, .bold), .white, w: 74, align: .right)
                    y += 24
                }
                header()
                for kind in LineKind.allCases {
                    let items = job.items.filter { $0.kind == kind }
                    guard !items.isEmpty else { continue }
                    _ = draw(L(kind == .labor ? "SERVICES" : kind == .part ? "ADD-ONS" : "FEES"), 48, y, font(8, .heavy), red); y += 14
                    for it in items {
                        if y > 660 { ctx.beginPage(); y = 40; header() }
                        var d = it.title
                        if !it.partNumber.isEmpty { d += "  #" + it.partNumber }
                        let h = draw(d, 48, y, font(9.5), w: 270)
                        let q = it.quantity == it.quantity.rounded() ? String(Int(it.quantity)) : String(format: "%.2f", it.quantity)
                        _ = draw(q, 330, y, mono(9.5), w: 70, align: .right)
                        _ = draw(store.money(it.unitPrice), 410, y, mono(9.5), w: 70, align: .right)
                        _ = draw(store.money(it.total), 490, y, mono(9.5, .semibold), w: 74, align: .right)
                        y += max(h, 13) + 5
                        UIColor(white: 0.9, alpha: 1).setFill(); UIRectFill(CGRect(x: 40, y: y - 3, width: 532, height: 0.5))
                    }
                    y += 4
                }
                if y > 600 { ctx.beginPage(); y = 40 }
                // totals
                y += 6
                var ty = y
                func row(_ l: String, _ v: String, bold: Bool = false, color: UIColor = .black) {
                    _ = draw(l, 360, ty, font(bold ? 11 : 9.5, bold ? .bold : .regular), color, w: 120, align: .right)
                    _ = draw(v, 484, ty, mono(bold ? 11 : 9.5, bold ? .bold : .regular), color, w: 80, align: .right)
                    ty += bold ? 18 : 14
                }
                row(L("Service"), store.money(t.labor)); row(L("Add-ons"), store.money(t.parts))
                if t.fees > 0 { row(L("Fees"), store.money(t.fees)) }
                if t.supplies > 0 { row(L("Supplies"), store.money(t.supplies)) }
                if t.discount > 0 { row(L("Discount"), "-" + store.money(t.discount)) }
                row(L("Tax"), store.money(t.tax))
                UIColor.black.setFill(); UIRectFill(CGRect(x: 380, y: ty, width: 192, height: 1)); ty += 5
                row(L("Total"), store.money(t.total), bold: true)
                if t.paid > 0 { row(L("Paid"), "-" + store.money(t.paid)); row(L("Balance due"), store.money(t.balance), bold: true, color: red) }
                // notes on the left
                var ny = y
                if !job.recommendations.isEmpty {
                    _ = draw(L("RECOMMENDED SERVICE"), 40, ny, font(8, .bold), grey); ny += 12
                    ny += draw(job.recommendations, 40, ny, font(9), w: 300) + 8
                }
                if !job.notes.isEmpty {
                    _ = draw(L("CONDITION NOTES"), 40, ny, font(8, .bold), grey); ny += 12
                    ny += draw(job.notes, 40, ny, font(9), w: 300) + 8
                }
                y = max(ty, ny) + 16
                if y > 690 { ctx.beginPage(); y = 40 }
                y += draw(shop.terms, 40, y, font(8), grey, w: 532) + 14
                // signature
                if let s = job.signature, let drawing = try? PKDrawing(data: s) {
                    let img = drawing.image(from: drawing.bounds.insetBy(dx: -6, dy: -6), scale: 2)
                    let h: CGFloat = 40, w = min(200, h * img.size.width / max(1, img.size.height))
                    img.draw(in: CGRect(x: 40, y: y, width: w, height: h))
                }
                UIColor.black.setFill(); UIRectFill(CGRect(x: 40, y: y + 44, width: 220, height: 0.7))
                _ = draw(isEstimate ? L("Customer authorization") : L("Customer signature"), 40, y + 48, font(8), grey)
                if !job.before.isEmpty || !job.after.isEmpty {
                    ctx.beginPage(); var py: CGFloat = 40
                    _ = draw(L("BEFORE & AFTER"), 40, py, font(14, .heavy), red); py += 26
                    let pairs = max(job.before.count, job.after.count)
                    for i in 0..<min(pairs, 3) {
                        for (col, arr) in [(0, job.before), (1, job.after)] where i < arr.count {
                            if let img = UIImage(data: arr[i]) {
                                let w: CGFloat = 258, h = w * img.size.height / max(1, img.size.width)
                                img.draw(in: CGRect(x: 40 + CGFloat(col) * 274, y: py, width: w, height: min(h, 220)))
                                _ = draw(col == 0 ? L("Before") : L("After"), 40 + CGFloat(col) * 274, py + min(h, 220) + 4, font(9, .bold), grey)
                            }
                        }
                        py += 250
                    }
                }
            }
            return url
        } catch { return nil }
    }
}

/// Finger signature pad (PencilKit).
struct SignaturePad: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    func makeUIView(context: Context) -> PKCanvasView {
        let v = PKCanvasView()
        v.drawingPolicy = .anyInput
        v.tool = PKInkingTool(.pen, color: .black, width: 3)
        v.backgroundColor = .white
        v.drawing = drawing
        v.delegate = context.coordinator
        return v
    }
    func updateUIView(_ v: PKCanvasView, context: Context) { if v.drawing != drawing { v.drawing = drawing } }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        let parent: SignaturePad
        init(_ p: SignaturePad) { parent = p }
        func canvasViewDrawingDidChange(_ v: PKCanvasView) { parent.drawing = v.drawing }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }
