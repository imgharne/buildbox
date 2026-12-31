import Foundation

enum Goal: String, CaseIterable, Codable, Identifiable {
    case flatBelly, loseWeight, slimLook, splits, posture
    var id: String { rawValue }
    var title: String {
        switch self {
        case .flatBelly: return L("Flat belly")
        case .loseWeight: return L("Lose weight")
        case .slimLook: return L("Long & lean look")
        case .splits: return L("Do the splits")
        case .posture: return L("Better posture")
        }
    }
    var icon: String {
        switch self {
        case .flatBelly: return "sparkles"
        case .loseWeight: return "scalemass"
        case .slimLook: return "figure.pilates"
        case .splits: return "figure.flexibility"
        case .posture: return "figure.stand"
        }
    }
}

enum Injury: String, CaseIterable, Codable, Identifiable {
    case none, lowerBack, knees, neck
    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: return L("No injuries")
        case .lowerBack: return L("Lower back")
        case .knees: return L("Knees")
        case .neck: return L("Neck")
        }
    }
}

struct QuizAnswers: Codable, Equatable {
    var name: String = ""
    var goal: Goal = .flatBelly
    var focus: Focus = .belly
    var level: Level = .beginner
    var minutes: Int = 15
    var injuries: Set<Injury> = [.none]
    var equipment: Set<Equipment> = [.mat]
}

enum DayFeedback: String, Codable { case tooEasy, justRight, tooHard, backHurts }

struct CompletedSession: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var workoutId: String
    var title: String
    var minutes: Int
    var calories: Int
    var feedback: DayFeedback?
}

struct HabitDay: Codable {
    var water: Int = 0          // glasses
    var steps: Bool = false
    var sleep: Bool = false
    var bloat: Int? = nil       // 1 (flat) ... 5 (very bloated)
}

struct WeightEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var kg: Double
    var waistCm: Double?
}

struct ProgressPhoto: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var fileName: String
    var kind: Kind
    var hipAngle: Double?        // splits scan
    var postureScore: Int?       // belly/posture scan
    enum Kind: String, Codable { case belly, splits }
}

struct MealEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var name: String
    var calories: Int
    var fileName: String?
}

struct ProgramProgress: Codable {
    var programId: String
    var completedDays: Set<Int> = []
    var goalDate: Date?
}
