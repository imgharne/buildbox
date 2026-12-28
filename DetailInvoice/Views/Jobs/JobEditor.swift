import SwiftUI
import PencilKit

struct JobEditor: View {
    @EnvironmentObject var store: ShopStore
    @Environment(\.dismiss) private var dismiss
    @State var job: Job
    @State private var editingItem: LineItem?
    @State private var pickCustomer = false
    @State private var newVehicle = false
    @State private var signing = false
    @State private var paying = false
    @State private var pdf: URL?

    var body: some View {
        let t = store.totals(job)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    statusBar
                    customerCard
                    concernCard
                    PhotosCard(before: $job.before, after: $job.after)
                    itemsCard
                    totalsCard(t)
                    notesCard
                    signatureCard
                    actions(t)
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(Text(verbatim: store.number(job)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { store.upsert(job); dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button { store.upsert(job); pdf = InvoicePDF.make(job, store: store) } label: { Image(systemName: "square.and.arrow.up") }
                        .accessibilityLabel(Text("Share PDF"))
                }
            }
            .sheet(item: $editingItem) { it in
                LineItemEditor(item: it) { updated in
                    if let i = job.items.firstIndex(where: { $0.id == updated.id }) { job.items[i] = updated } else { job.items.append(updated) }
                } onDelete: { job.items.removeAll { $0.id == it.id } }
            }
            .sheet(isPresented: $pickCustomer) {
                CustomerPicker { c, v in job.customerID = c.id; job.vehicleID = v?.id ?? store.vehicles(of: c.id).first?.id }
            }
            .sheet(isPresented: $newVehicle) {
                if let cid = job.customerID { VehicleEditor(vehicle: Vehicle(customerID: cid)) { v in store.upsert(v); job.vehicleID = v.id } }
            }
            .sheet(isPresented: $signing) { SignatureSheet(data: $job.signature) }
            .sheet(isPresented: $paying) {
                PaymentSheet(balance: t.balance) { p in
                    job.payments.append(p)
                    if store.totals(job).balance <= 0.004 { job.status = .paid }
                }
            }
            .sheet(item: $pdf) { u in ShareSheet(items: [u]) }
        }
        .preferredColorScheme(.light)
    }

    // MARK: sections
    private var statusBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(JobStatus.allCases) { s in
                    Button { job.status = s } label: {
                        Text(s.title).font(.system(size: 12, weight: .heavy).width(.condensed)).textCase(.uppercase)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .foregroundStyle(job.status == s ? Color.black : Theme.dim)
                            .background(job.status == s ? s.color : Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var customerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("Customer & vehicle")
            Button { pickCustomer = true } label: {
                HStack {
                    Image(systemName: "person.crop.circle.fill").font(.title2).foregroundStyle(Theme.dim)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: store.customer(job.customerID)?.name ?? L("Choose customer")).font(.headline).foregroundStyle(Theme.ink)
                        if let p = store.customer(job.customerID)?.phone, !p.isEmpty { Text(verbatim: p).font(.caption).foregroundStyle(Theme.dim) }
                    }
                    Spacer(); Image(systemName: "chevron.right").foregroundStyle(Theme.dim)
                }
            }.buttonStyle(.plain)
            if let cid = job.customerID {
                Divider().overlay(Theme.chrome)
                let vs = store.vehicles(of: cid)
                Menu {
                    ForEach(vs) { v in Button(v.title) { job.vehicleID = v.id } }
                    Button { newVehicle = true } label: { Label("Add vehicle", systemImage: "plus") }
                } label: {
                    HStack {
                        Image(systemName: "car.side.fill").foregroundStyle(Theme.dim)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: store.vehicle(job.vehicleID)?.title ?? L("Choose vehicle")).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                            if let v = store.vehicle(job.vehicleID) {
                                Text(verbatim: [v.plate, v.vin].filter { !$0.isEmpty }.joined(separator: " · ")).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                            }
                        }
                        Spacer(); Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Theme.dim)
                    }
                }
            }
        }
        .drawer()
    }

    private var concernCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("Requests")
            TextField("Mileage", text: $job.mileageIn).keyboardType(.numbersAndPunctuation).font(Theme.mono(15)).fieldStyle()
            TextField("What the customer wants (e.g. pet hair, odor, swirls)", text: $job.complaint, axis: .vertical).lineLimit(2...5).fieldStyle()
        }
        .drawer()
    }

    private var itemsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                label("Services & add-ons")
                Spacer()
                Menu {
                    ForEach(store.presets) { p in
                        Button(p.title) { job.items += p.items.map { var i = $0; i.id = UUID(); if i.kind == .labor { i.unitPrice = store.shop.laborRate }; return i } }
                    }
                } label: { Label("Quick add", systemImage: "bolt.fill").font(.caption.bold()).foregroundStyle(Theme.amber) }
            }
            if job.items.isEmpty {
                Text("Add services, add-ons or fees, or use Quick add for packages.").font(.footnote).foregroundStyle(Theme.dim)
            }
            ForEach(job.items) { it in
                Button { editingItem = it } label: {
                    HStack(spacing: 10) {
                        Image(systemName: it.kind.icon).font(.footnote).foregroundStyle(it.kind == .labor ? Theme.amber : it.kind == .part ? Theme.ink : Theme.dim).frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: it.title.ifEmpty(L("Untitled"))).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(2).multilineTextAlignment(.leading)
                            Text(verbatim: detail(it)).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                        }
                        Spacer()
                        Text(verbatim: store.money(it.total)).font(Theme.mono(14, .semibold)).foregroundStyle(Theme.ink)
                    }
                    .padding(.vertical, 4)
                }.buttonStyle(.plain)
            }
            HStack(spacing: 8) {
                ForEach(LineKind.allCases) { k in
                    Button {
                        editingItem = LineItem(kind: k, quantity: 1, unitPrice: k == .labor ? store.shop.laborRate : 0, taxable: k != .fee)
                    } label: {
                        Label(k.title, systemImage: "plus").font(.system(size: 13, weight: .bold).width(.condensed)).textCase(.uppercase)
                            .frame(maxWidth: .infinity).padding(.vertical, 9).foregroundStyle(Theme.ink)
                            .background(Theme.drawer).clipShape(RoundedRectangle(cornerRadius: 6))
                    }.buttonStyle(.plain)
                }
            }
        }
        .drawer()
    }

    private func detail(_ it: LineItem) -> String {
        let q = it.quantity == it.quantity.rounded() ? String(Int(it.quantity)) : String(format: "%.2f", it.quantity)
        let unit = it.kind == .labor ? L("×") : "×"
        var s = "\(q) × \(store.money(it.unitPrice))"
        if !it.partNumber.isEmpty { s += "  #\(it.partNumber)" }
        return s
    }

    private func totalsCard(_ t: Totals) -> some View {
        VStack(spacing: 6) {
            row("Service", t.labor); row("Add-ons", t.parts)
            if t.fees > 0 { row("Fees", t.fees) }
            if t.supplies > 0 { row("Supplies", t.supplies) }
            HStack {
                Text("Discount").foregroundStyle(Theme.dim)
                Spacer()
                TextField("0", value: $job.discount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).font(Theme.mono(14)).frame(width: 90)
            }.font(.subheadline)
            row("Tax", t.tax)
            Rectangle().fill(Theme.chrome).frame(height: 1).padding(.vertical, 4)
            HStack {
                Text("Total").font(Theme.display(22)).foregroundStyle(Theme.ink)
                Spacer()
                Text(verbatim: store.money(t.total)).font(Theme.mono(22, .bold)).foregroundStyle(Theme.ink)
            }
            if t.paid > 0 {
                row("Paid", -t.paid)
                HStack {
                    Text("Balance due").font(.headline).foregroundStyle(Theme.primary)
                    Spacer()
                    Text(verbatim: store.money(t.balance)).font(Theme.mono(17, .bold)).foregroundStyle(Theme.primary)
                }
            }
        }
        .drawer()
    }
    private func row(_ l: LocalizedStringKey, _ v: Double) -> some View {
        HStack { Text(l).foregroundStyle(Theme.dim); Spacer(); Text(verbatim: store.money(v)).font(Theme.mono(14)).foregroundStyle(Theme.ink) }.font(.subheadline)
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("Notes")
            TextField("Condition notes (scratches, stains, odor)", text: $job.notes, axis: .vertical).lineLimit(2...6).fieldStyle()
            TextField("Recommended service for next visit", text: $job.recommendations, axis: .vertical).lineLimit(2...6).fieldStyle()
        }
        .drawer()
    }

    private var signatureCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            label(job.status == .estimate || job.status == .approved ? "Customer authorization" : "Customer signature")
            Button { signing = true } label: {
                Group {
                    if let d = job.signature, let dr = try? PKDrawing(data: d), !dr.strokes.isEmpty {
                        Image(uiImage: dr.image(from: dr.bounds.insetBy(dx: -8, dy: -8), scale: 2)).resizable().scaledToFit().frame(height: 60)
                    } else {
                        Label("Tap to sign", systemImage: "signature").font(.subheadline.bold()).foregroundStyle(Color.black.opacity(0.5))
                    }
                }
                .frame(maxWidth: .infinity).frame(height: 76).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 6))
            }.buttonStyle(.plain)
        }
        .drawer()
    }

    private func actions(_ t: Totals) -> some View {
        VStack(spacing: 10) {
            if job.status == .estimate {
                ThemedButton(title: "Customer approved", icon: "checkmark.seal.fill", color: Color(red: 0.25, green: 0.52, blue: 0.95)) { job.status = .approved }
            } else if job.status == .approved || job.status == .inProgress {
                ThemedButton(title: "Create invoice", icon: "doc.text.fill") { job.status = .invoiced; store.upsert(job) }
            } else if job.status == .invoiced {
                ThemedButton(title: "Record payment", icon: "creditcard.fill", color: Theme.green) { paying = true }
            }
            Button { store.upsert(job); pdf = InvoicePDF.make(job, store: store) } label: {
                Label(job.status == .estimate || job.status == .approved ? "Send estimate PDF" : "Send invoice PDF", systemImage: "paperplane.fill")
                    .font(.system(size: 16, weight: .heavy).width(.condensed)).textCase(.uppercase)
                    .frame(maxWidth: .infinity).padding(.vertical, 14).foregroundStyle(Theme.ink)
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.ink.opacity(0.4), lineWidth: 1.5))
            }.buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private func label(_ t: LocalizedStringKey) -> some View {
        Text(t).font(.system(size: 12, weight: .heavy).width(.condensed)).textCase(.uppercase).tracking(0.8).foregroundStyle(Theme.dim).padding(.top, 4)
    }
}

extension View {
    func fieldStyle() -> some View {
        padding(10).background(Theme.drawer).clipShape(RoundedRectangle(cornerRadius: 6)).foregroundStyle(Theme.ink)
    }
}

// MARK: - Line item editor

struct LineItemEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var item: LineItem
    let onSave: (LineItem) -> Void
    let onDelete: () -> Void
    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $item.kind) { ForEach(LineKind.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                Section {
                    TextField(item.kind == .labor ? "Service (e.g. Full interior)" : item.kind == .part ? "Add-on name" : "Fee description", text: $item.title, axis: .vertical)
                    if item.kind == .part { TextField("Product / SKU (optional)", text: $item.partNumber) }
                }
                Section {
                    HStack {
                        Text(item.kind == .labor ? "Quantity" : "Quantity")
                        Spacer()
                        TextField("1", value: $item.quantity, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100)
                    }
                    HStack {
                        Text(item.kind == .labor ? "Price" : "Unit price")
                        Spacer()
                        TextField("0", value: $item.unitPrice, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100)
                    }
                    Toggle("Taxable", isOn: $item.taxable)
                }
                Section { Button("Delete line", role: .destructive) { onDelete(); dismiss() } }
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle(item.kind == .labor ? "Service" : item.kind == .part ? "Add-on" : "Fee")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { onSave(item); dismiss() }.bold() }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(.light)
    }
}

// MARK: - Payment

struct PaymentSheet: View {
    @Environment(\.dismiss) private var dismiss
    let balance: Double
    let onSave: (Payment) -> Void
    @State private var p = Payment()
    private let methods = ["Card", "Cash", "Check", "Transfer", "Other"]
    var body: some View {
        NavigationStack {
            Form {
                HStack { Text("Amount"); Spacer(); TextField("0", value: $p.amount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 120) }
                Picker("Method", selection: $p.method) { ForEach(methods, id: \.self) { Text(LocalizedStringKey($0)).tag($0) } }
                DatePicker("Date", selection: $p.date, displayedComponents: .date)
            }
            .scrollContentBackground(.hidden).background(Theme.bg)
            .navigationTitle("Record payment").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { onSave(p); dismiss() }.bold().disabled(p.amount <= 0) }
            }
            .onAppear { p.amount = balance }
        }
        .presentationDetents([.medium])
        .preferredColorScheme(.light)
    }
}

// MARK: - Signature

struct SignatureSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var data: Data?
    @State private var drawing = PKDrawing()
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text("Sign with your finger").font(.subheadline).foregroundStyle(Theme.dim)
                SignaturePad(drawing: $drawing).frame(height: 240).clipShape(RoundedRectangle(cornerRadius: 8))
                Button("Clear") { drawing = PKDrawing() }.foregroundStyle(Theme.amber)
                Spacer()
            }
            .padding(16).background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Signature").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { data = drawing.strokes.isEmpty ? nil : drawing.dataRepresentation(); dismiss() }.bold() }
            }
            .onAppear { if let d = data, let dr = try? PKDrawing(data: d) { drawing = dr } }
        }
        .preferredColorScheme(.light)
    }
}

import PhotosUI

/// Before / after photos: the premium hook for detailers.
struct PhotosCard: View {
    @Binding var before: [Data]
    @Binding var after: [Data]
    @State private var side = 0
    @State private var items: [PhotosPickerItem] = []
    @State private var camera = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Before & after").font(.system(size: 12, weight: .heavy).width(.condensed)).textCase(.uppercase).tracking(0.8).foregroundStyle(Theme.dim)
            Picker("", selection: $side) { Text("Before").tag(0); Text("After").tag(1) }.pickerStyle(.segmented)
            let list = side == 0 ? before : after
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(list.enumerated()), id: \.offset) { i, d in
                        if let img = UIImage(data: d) {
                            Image(uiImage: img).resizable().scaledToFill().frame(width: 110, height: 82).clipShape(RoundedRectangle(cornerRadius: 10))
                                .contextMenu { Button("Delete", role: .destructive) { if side == 0 { before.remove(at: i) } else { after.remove(at: i) } } }
                        }
                    }
                    PhotosPicker(selection: $items, maxSelectionCount: 6, matching: .images) {
                        tile("photo.on.rectangle.angled", "Library")
                    }
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button { camera = true } label: { tile("camera.fill", "Camera") }.buttonStyle(.plain)
                    }
                }
            }
            if !before.isEmpty && !after.isEmpty, let b = UIImage(data: before[0]), let a = UIImage(data: after[0]) {
                CompareSlider(before: b, after: a).frame(height: 190).clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .drawer()
        .onChange(of: items) { _, new in
            Task {
                for it in new { if let d = try? await it.loadTransferable(type: Data.self), let j = Self.shrink(d) { if side == 0 { before.append(j) } else { after.append(j) } } }
                items = []
            }
        }
        .fullScreenCover(isPresented: $camera) { CameraView { img in if let j = img.jpegData(compressionQuality: 0.7).flatMap(Self.shrink) { if side == 0 { before.append(j) } else { after.append(j) } } }.ignoresSafeArea() }
    }
    private func tile(_ icon: String, _ t: LocalizedStringKey) -> some View {
        VStack(spacing: 6) { Image(systemName: icon).font(.title3); Text(t).font(.caption2.bold()) }
            .frame(width: 82, height: 82).foregroundStyle(Theme.primary).background(Theme.primary.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 10))
    }
    static func shrink(_ d: Data) -> Data? {
        guard let img = UIImage(data: d) else { return nil }
        let s = min(1, 1400 / max(img.size.width, img.size.height))
        let r = UIGraphicsImageRenderer(size: CGSize(width: img.size.width * s, height: img.size.height * s))
        return r.image { _ in img.draw(in: CGRect(origin: .zero, size: r.format.bounds.size)) }.jpegData(compressionQuality: 0.75)
    }
}

/// Drag the handle to reveal the after photo over the before photo.
struct CompareSlider: View {
    let before: UIImage
    let after: UIImage
    @State private var x: CGFloat = 0.5
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Image(uiImage: before).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                Image(uiImage: after).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                    .mask(HStack(spacing: 0) { Rectangle().frame(width: g.size.width * x); Spacer(minLength: 0) })
                Rectangle().fill(.white).frame(width: 3).offset(x: g.size.width * x - 1.5)
                Circle().fill(.white).frame(width: 30, height: 30).overlay(Image(systemName: "arrow.left.and.right").font(.caption.bold()).foregroundStyle(.black))
                    .offset(x: g.size.width * x - 15)
                HStack { Text("After").padding(6).background(.black.opacity(0.5)); Spacer(); Text("Before").padding(6).background(.black.opacity(0.5)) }
                    .font(.caption2.bold()).foregroundStyle(.white).padding(8).frame(maxHeight: .infinity, alignment: .top)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in x = min(1, max(0, v.location.x / g.size.width)) })
        }
    }
}

struct CameraView: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController { let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView
        init(_ p: CameraView) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImage(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
