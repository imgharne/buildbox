import SwiftUI
import PhotosUI
import UIKit

/// Camera (falls back to library on Simulator).
struct ImagePicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (UIImage) -> Void
        init(onPick: @escaping (UIImage) -> Void) { self.onPick = onPick }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { onPick(img) }
            picker.dismiss(animated: true)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { picker.dismiss(animated: true) }
    }
}

struct MealLogView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var ads: AdManager
    @Environment(\.dismiss) private var dismiss
    @State private var showCamera = false
    @State private var image: UIImage?
    @State private var name = ""
    @State private var portion = 1
    @State private var type = MealType.balanced

    enum MealType: String, CaseIterable, Identifiable {
        case salad, balanced, pasta, dessert, snack, drink
        var id: String { rawValue }
        var title: String { L(rawValue.capitalized) }
        var kcal: Int { switch self { case .salad: 280; case .balanced: 520; case .pasta: 700; case .dessert: 420; case .snack: 200; case .drink: 150 } }
    }

    private var estimate: Int { Int(Double(type.kcal) * [0.6, 1.0, 1.5][portion]) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button { showCamera = true } label: {
                        if let image {
                            Image(uiImage: image).resizable().scaledToFill().frame(height: 200).clipped().clipShape(RoundedRectangle(cornerRadius: 14))
                        } else {
                            Label("Snap your meal", systemImage: "camera.fill").frame(maxWidth: .infinity, minHeight: 120)
                        }
                    }
                }
                Section("Quick estimate") {
                    TextField(L("Meal name"), text: $name)
                    Picker("Type", selection: $type) { ForEach(MealType.allCases) { Text($0.title).tag($0) } }
                    Picker("Portion", selection: $portion) {
                        Text("Small").tag(0); Text("Regular").tag(1); Text("Large").tag(2)
                    }.pickerStyle(.segmented)
                    HStack { Text("Estimated"); Spacer(); Text(String(format: L("%d kcal"), estimate)).bold().foregroundStyle(Theme.deepRose) }
                }
                Section("Today") {
                    ForEach(store.meals.filter { Calendar.current.isDateInToday($0.date) }) { m in
                        HStack { Text(m.name); Spacer(); Text(String(format: L("%d kcal"), m.calories)).foregroundStyle(.secondary) }
                    }
                }
            }
            .navigationTitle("Meal log")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.meals.append(MealEntry(date: Date(), name: name.isEmpty ? type.title : name, calories: estimate,
                                                     fileName: image.flatMap { store.saveImage($0) }))
                        image = nil; name = ""
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { ads.trigger(.itemSaved) }
                    }
                }
            }
            .sheet(isPresented: $showCamera) { ImagePicker { image = $0 }.ignoresSafeArea() }
        }
    }
}
