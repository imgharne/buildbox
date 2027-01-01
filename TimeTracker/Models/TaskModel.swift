import Foundation

struct TaskItem: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var category: String
    var notes: String = ""
    var startTime: Date?
    var accumulatedTime: TimeInterval = 0
    var isRunning: Bool = false
    var createdAt: Date = Date()
    
    var totalDuration: TimeInterval {
        if let start = startTime, isRunning {
            return accumulatedTime + Date().timeIntervalSince(start)
        }
        return accumulatedTime
    }
}
