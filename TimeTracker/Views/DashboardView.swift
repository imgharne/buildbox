import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showingAddTask = false
    @State private var showingSettings = false
    
    var activeTask: TaskItem? {
        guard let id = viewModel.activeTaskId else { return nil }
        return viewModel.tasks.first(where: { $0.id == id })
    }
    
    var body: some View {
        VStack(spacing: 0) {
            List {
                // Section 1: Active Timer Ring (Header)
                Section {
                    VStack {
                        CircularProgressView(progress: activeTask != nil ? 0.7 : 0.0)
                            .frame(width: 200, height: 200)
                            .overlay(
                                VStack {
                                    Text(activeTask?.title ?? "No Active Task")
                                        .font(.headline)
                                        .foregroundColor(activeTask == nil ? .gray : .primary)
                                    Text(formatTime(activeTask?.totalDuration ?? 0))
                                        .font(.largeTitle)
                                        .monospacedDigit()
                                        .foregroundColor(activeTask == nil ? .gray : .primary)
                                }
                            )
                            .frame(maxWidth: .infinity) // Center in list
                        
                        if let task = activeTask {
                            Button(action: { viewModel.stopTask(id: task.id) }) {
                                Label("Stop", systemImage: "stop.circle.fill")
                                    .font(.title3)
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .foregroundColor(.red)
                                    .cornerRadius(20)
                            }
                            .buttonStyle(PlainButtonStyle()) // Prevent list row selection
                        } else {
                            Button(action: { showingAddTask = true }) {
                                Label("Start New Task", systemImage: "play.circle.fill")
                                    .font(.title3)
                                    .padding()
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .cornerRadius(20)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.vertical)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                
                // Section 2: Task List
                Section(header: Text("Recent Tasks")) {
                    ForEach(viewModel.tasks) { task in
                        NavigationLink(destination: TaskDetailView(task: task)) {
                            TaskRowView(task: task)
                        }
                    }
                    .onDelete(perform: viewModel.deleteTask)
                }
            }
            .listStyle(.insetGrouped) // Modern iOS look
            .navigationTitle("Dashboard")
            .toolbar {
                 ToolbarItem(placement: .navigationBarTrailing) {
                     Button(action: { showingSettings = true }) {
                         Image(systemName: "gearshape")
                     }
                 }
            }
            
            if viewModel.isTrackingAuthorized {
                 AdBannerView()
                    .frame(height: 50)
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationView {
                SettingsView()
            }
        }
        .sheet(isPresented: $showingAddTask, onDismiss: {
            if viewModel.isTrackingAuthorized {
                 InterstitialAdManager.shared.showAd()
            }
        }) {
            AddTaskView()
        }
    }
    
    func formatTime(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = Int(interval) / 60 % 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}

struct TaskRowView: View {
    let task: TaskItem
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(task.title)
                    .font(.headline)
                Text(task.category)
                    .font(.caption)
                    .padding(4)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(4)
            }
            
            Spacer()
            
            if task.isRunning {
                Image(systemName: "stop.circle.fill")
                    .foregroundColor(.red)
                    .font(.title2)
                    .onTapGesture {
                        viewModel.stopTask(id: task.id)
                    }
            } else {
                Image(systemName: "play.circle.fill")
                    .foregroundColor(.green)
                    .font(.title2)
                    .onTapGesture {
                        viewModel.startTask(id: task.id)
                    }
            }
        }
        .padding(.vertical, 4)
    }
}
