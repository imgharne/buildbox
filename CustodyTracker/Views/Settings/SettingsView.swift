import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var purchases: PurchaseManager
    @State private var confirmDelete = false
    @State private var confirmDelete2 = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(purchases.isPremium ? "Premium active" : "Premium inactive", systemImage: "crown.fill")
                    Button("Restore purchases") { Task { await purchases.restore() } }
                    Link("Manage subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                }
                AppSettingsSections()
                Section {
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Delete my data", systemImage: "trash") }
                } header: { Text("Your data") } footer: {
                    Text("There is no account and no server: everything is stored only on this device. Deleting erases it permanently. Subscriptions are managed by Apple in Settings › Apple ID › Subscriptions.")
                }
                Section {
                    Link("Privacy policy", destination: AppConfig.privacyURL)
                    Link("Terms of use", destination: AppConfig.termsURL)
                    Link("Support", destination: AppConfig.supportURL)
                }
                Section {
                    Text(String(format: L("Version %@"), Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"))
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden).background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Settings")
            .confirmationDialog("Delete my data?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { confirmDelete2 = true }
            } message: { Text("All your data will be erased from this device.") }
            .alert("This can't be undone", isPresented: $confirmDelete2) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    AppSupport.deleteAllData()
                    if let id = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: id) }
                    UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
                }
            } message: { Text("All your data will be permanently deleted.") }
        }
    }
}
