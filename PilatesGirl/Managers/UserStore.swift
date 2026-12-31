import Foundation
import SwiftUI
import Combine
import UIKit

/// Single source of truth for user data. Persisted as JSON in Documents.
@MainActor
final class UserStore: ObservableObject {
    static let shared = UserStore()

    @Published var quiz = QuizAnswers()                  { didSet { save() } }
    @Published var sessions: [CompletedSession] = []     { didSet { save() } }
    @Published var habits: [String: HabitDay] = [:]      { didSet { save() } }
    @Published var weights: [WeightEntry] = []           { didSet { save() } }
    @Published var photos: [ProgressPhoto] = []          { didSet { save() } }
    @Published var meals: [MealEntry] = []               { didSet { save() } }
    @Published var programs: [String: ProgramProgress] = [:] { didSet { save() } }
    @Published var difficultyOffset: Int = 0             { didSet { save() } }   // -2...+3
    @Published var avoidBackRisk = false                 { didSet { save() } }
    @Published var moodBoard: [String] = ["🎀", "🧘‍♀️", "🍵", "🌸"] { didSet { save() } }
    @Published var outfit: String = "Matcha set"          { didSet { save() } }
    @Published var extraSessionsUnlocked: [String: Int] = [:] { didSet { save() } }
    @Published var waterGoal = 8                          { didSet { save() } }

    private var loading = false
    private struct Snapshot: Codable {
        var quiz: QuizAnswers; var sessions: [CompletedSession]; var habits: [String: HabitDay]
        var weights: [WeightEntry]; var photos: [ProgressPhoto]; var meals: [MealEntry]
        var programs: [String: ProgramProgress]; var difficultyOffset: Int; var avoidBackRisk: Bool
        var moodBoard: [String]; var outfit: String; var extraSessionsUnlocked: [String: Int]; var waterGoal: Int
    }

    private var url: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("pilatesgirl.json")
    }

    private init() { load() }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        loading = true
        quiz = s.quiz; sessions = s.sessions; habits = s.habits; weights = s.weights; photos = s.photos
        meals = s.meals; programs = s.programs; difficultyOffset = s.difficultyOffset; avoidBackRisk = s.avoidBackRisk
        moodBoard = s.moodBoard; outfit = s.outfit; extraSessionsUnlocked = s.extraSessionsUnlocked; waterGoal = s.waterGoal
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let s = Snapshot(quiz: quiz, sessions: sessions, habits: habits, weights: weights, photos: photos, meals: meals,
                         programs: programs, difficultyOffset: difficultyOffset, avoidBackRisk: avoidBackRisk,
                         moodBoard: moodBoard, outfit: outfit, extraSessionsUnlocked: extraSessionsUnlocked, waterGoal: waterGoal)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    // MARK: - Dates
    static func key(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    var today: HabitDay {
        get { habits[Self.key()] ?? HabitDay() }
        set { habits[Self.key()] = newValue }
    }

    // MARK: - Sessions & limits
    var sessionsToday: Int {
        sessions.filter { Calendar.current.isDateInToday($0.date) }.count
    }

    /// Free tier: 1 workout per day (+1 per rewarded ad watched).
    func canStartWorkout(isPremium: Bool) -> Bool {
        if isPremium { return true }
        return sessionsToday < 1 + (extraSessionsUnlocked[Self.key()] ?? 0)
    }

    func unlockExtraSession() { extraSessionsUnlocked[Self.key(), default: 0] += 1 }

    func complete(_ workout: Workout, programId: String? = nil, day: Int? = nil, feedback: DayFeedback?) {
        let kcal = Int(Double(workout.totalSeconds) / 60.0 * 5.5)
        sessions.append(CompletedSession(date: Date(), workoutId: workout.id, title: workout.title,
                                         minutes: workout.minutes, calories: kcal, feedback: feedback))
        if let programId, let day {
            var p = programs[programId] ?? ProgramProgress(programId: programId)
            p.completedDays.insert(day)
            programs[programId] = p
        }
        PlanEngine.apply(feedback: feedback, to: self)
    }

    var streak: Int {
        let days = Set(sessions.map { Self.key($0.date) })
        var count = 0
        var date = Date()
        if !days.contains(Self.key(date)) { date = Calendar.current.date(byAdding: .day, value: -1, to: date)! }
        while days.contains(Self.key(date)) {
            count += 1
            date = Calendar.current.date(byAdding: .day, value: -1, to: date)!
        }
        return count
    }

    var totalMinutes: Int { sessions.reduce(0) { $0 + $1.minutes } }

    func caloriesBurned(on date: Date = Date()) -> Int {
        sessions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.calories }
    }
    func caloriesEaten(on date: Date = Date()) -> Int {
        meals.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.calories }
    }

    // MARK: - Images
    func saveImage(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        do { try data.write(to: dir.appendingPathComponent(name)); return name } catch { return nil }
    }
    func image(named name: String) -> UIImage? {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return UIImage(contentsOfFile: dir.appendingPathComponent(name).path)
    }
}
