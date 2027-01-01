import SwiftUI

struct TaskDetailView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State var task: TaskItem
    @State private var showingCategoryPicker = false
    @State private var notes: String = ""
    @State private var editedTime: TimeInterval = 0
    @State private var isEditingTime = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Task Name Input
                TextField("Task Name", text: $task.title)
                    .font(.title)
                    .bold()
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                
                // Timer Control Section
                VStack {
                    Text(formatTime(task.totalDuration))
                        .font(.system(size: 60, weight: .bold, design: .monospaced))
                        .onTapGesture {
                            editedTime = task.totalDuration
                            isEditingTime = true
                        }
                    
                    HStack(spacing: 30) {
                        Button(action: {
                            if task.isRunning {
                                viewModel.stopTask(id: task.id)
                            } else {
                                viewModel.startTask(id: task.id)
                            }
                            // Refresh local state
                            if let updated = viewModel.tasks.first(where: { $0.id == task.id }) {
                                task = updated
                            }
                        }) {
                            Image(systemName: task.isRunning ? "pause.circle.fill" : "play.circle.fill")
                                .resizable()
                                .frame(width: 64, height: 64)
                                .foregroundColor(task.isRunning ? .red : .green)
                        }
                        
                        Button(action: {
                            // Reset logic
                            viewModel.resetTask(id: task.id)
                             if let updated = viewModel.tasks.first(where: { $0.id == task.id }) {
                                task = updated
                            }
                        }) {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .resizable()
                                .frame(width: 50, height: 50)
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding()
                
                // Category Selector
                HStack {
                    Text("Category")
                    Spacer()
                    Picker("Category", selection: $task.category) {
                        ForEach(viewModel.categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                
                // Notes Section
                VStack(alignment: .leading) {
                    Text("Notes")
                        .font(.headline)
                    TextEditor(text: $notes)
                        .frame(height: 100)
                        .padding(4)
                        .background(Color(UIColor.systemBackground))
                        .cornerRadius(8)
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                
                // Toggle Daily/Weekly View (Placeholder for logic)
                Picker("View", selection: .constant(0)) {
                    Text("Daily").tag(0)
                    Text("Weekly").tag(1)
                }
                .pickerStyle(.segmented)
                
                Spacer()
                
                if viewModel.isTrackingAuthorized {
                     AdBannerView()
                        .frame(height: 50)
                }
            }
            .padding()
        }
        .navigationTitle("Task Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Save") {
                    task.notes = notes
                    viewModel.updateTask(task)
                    dismiss()
                }
            }
        }
        .onAppear {
            notes = task.notes
        }
        .sheet(isPresented: $isEditingTime) {
            // Simple time editor sheet
            VStack {
                Text("Edit Time")
                // Implementation for manual time edit
                Button("Done") { isEditingTime = false }
            }
            .presentationDetents([.fraction(0.3)])
        }
    }
    
    func formatTime(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = Int(interval) / 60 % 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
