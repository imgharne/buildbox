import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var notificationsEnabled = false
    @State private var showingCategoryManager = false
    
    // Check if we are presented as a sheet to conditionally show the "Done" button
    @Environment(\.isPresented) var isPresented
    
    var body: some View {
        Form {
            Section(header: Text("Appearance")) {
                Toggle("Dark Mode", isOn: $viewModel.isDarkMode)
            }
            
            Section(header: Text("Task Categories")) {
                Button("Manage Categories") {
                    showingCategoryManager = true
                }
            }
            
            Section(header: Text("Notifications")) {
                Toggle("Enable Reminders", isOn: $notificationsEnabled)
                if notificationsEnabled {
                    DatePicker("Daily Reminder", selection: .constant(Date()), displayedComponents: .hourAndMinute)
                }
            }
            
            Section(header: Text("About")) {
                Text("Version 1.0.0")
            }
        }
        .navigationTitle("Settings")
        .toolbar {
            // Only show Done button if presented as a sheet (not in a TabView)
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        }
        .sheet(isPresented: $showingCategoryManager) {
            CategoryManagerView()
        }
    }
}

struct CategoryManagerView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @State private var newCategory = ""
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Add New")) {
                    HStack {
                        TextField("New Category", text: $newCategory)
                        Button(action: {
                            if !newCategory.isEmpty {
                                viewModel.addCategory(newCategory)
                                newCategory = ""
                            }
                        }) {
                            Image(systemName: "plus.circle.fill")
                        }
                    }
                }
                
                Section(header: Text("Existing Categories")) {
                    ForEach(viewModel.categories, id: \.self) { cat in
                        Text(cat)
                    }
                    .onDelete { indexSet in
                        indexSet.forEach { index in
                            let cat = viewModel.categories[index]
                            viewModel.deleteCategory(cat)
                        }
                    }
                }
            }
            .navigationTitle("Manage Categories")
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
    }
}
