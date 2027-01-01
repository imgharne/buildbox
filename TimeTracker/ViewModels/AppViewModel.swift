import SwiftUI
import Combine

class AppViewModel: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var tasks: [TaskItem] = []
    @Published var activeTaskId: UUID?
    @Published var isDarkMode: Bool = false
    @Published var categories: [String] = ["Work", "Personal", "Study", "Exercise", "Other"]
    @Published var isTrackingAuthorized: Bool = false
    @Published var hasSeenOnboarding: Bool = false
    
    private var timer: Timer?
    
    init() {
        // Empty init, data will be loaded from persistence or start fresh
    }
    
    func completeOnboarding() {
        withAnimation {
            hasSeenOnboarding = true
        }
    }
    
    func login() {
        withAnimation {
            isAuthenticated = true
        }
    }
    
    func startTask(id: UUID) {
        if let currentId = activeTaskId, currentId != id {
            stopTask(id: currentId)
        }
        
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            tasks[index].startTime = Date()
            tasks[index].isRunning = true
            activeTaskId = id
            startTimer()
        }
    }
    
    func stopTask(id: UUID) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            if let start = tasks[index].startTime {
                tasks[index].accumulatedTime += Date().timeIntervalSince(start)
            }
            tasks[index].startTime = nil
            tasks[index].isRunning = false
            if activeTaskId == id {
                activeTaskId = nil
                stopTimer()
            }
        }
    }
    
    func addNewTask(title: String, category: String) {
        let newTask = TaskItem(title: title, category: category)
        tasks.append(newTask)
    }
    
    func deleteTask(at offsets: IndexSet) {
        tasks.remove(atOffsets: offsets)
    }
    
    func handleAppBackground() {
        // Auto-pause logic if setting enabled
    }
    
    func resetTask(id: UUID) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            tasks[index].startTime = nil
            tasks[index].isRunning = false
            tasks[index].accumulatedTime = 0
            if activeTaskId == id {
                activeTaskId = nil
                stopTimer()
            }
        }
    }
    
    func updateTask(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        }
    }
    
    func addCategory(_ category: String) {
        if !categories.contains(category) {
            categories.append(category)
        }
    }
    
    func deleteCategory(_ category: String) {
        categories.removeAll { $0 == category }
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.objectWillChange.send()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
