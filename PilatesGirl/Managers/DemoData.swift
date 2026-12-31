import Foundation

/// Sample history used for App Store screenshots (launch argument -demoData).
@MainActor
enum DemoData {
    static func seed(_ s: UserStore) {
        let cal = Calendar.current
        var q = QuizAnswers()
        q.name = "Mia"; q.goal = .flatBelly; q.focus = .belly; q.level = .beginner; q.minutes = 15
        q.equipment = [.mat, .wall]
        s.quiz = q
        var sessions: [CompletedSession] = []
        for d in 1...12 {
            let date = cal.date(byAdding: .day, value: -d, to: Date())!
            sessions.append(CompletedSession(date: date, workoutId: "belly-\(12 - d)", title: "Belly Reset",
                                             minutes: 14, calories: 78, feedback: .justRight))
        }
        s.sessions = sessions
        var p = ProgramProgress(programId: "belly-reset"); p.completedDays = Set(0..<12)
        var sp = ProgramProgress(programId: "front-splits"); sp.completedDays = Set(0..<9)
        sp.goalDate = cal.date(byAdding: .day, value: 21, to: Date())
        s.programs = ["belly-reset": p, "front-splits": sp]
        s.weights = (0..<8).map { i in
            WeightEntry(date: cal.date(byAdding: .day, value: -7 * (7 - i), to: Date())!,
                        kg: 64.8 - Double(i) * 0.45, waistCm: 76 - Double(i) * 0.7)
        }
        s.photos = [
            ProgressPhoto(date: cal.date(byAdding: .day, value: -14, to: Date())!, fileName: "", kind: .splits, hipAngle: 128),
            ProgressPhoto(date: cal.date(byAdding: .day, value: -7, to: Date())!, fileName: "", kind: .splits, hipAngle: 136),
            ProgressPhoto(date: Date(), fileName: "", kind: .splits, hipAngle: 143),
        ]
        s.meals = [
            MealEntry(date: Date(), name: "Matcha oats", calories: 320),
            MealEntry(date: Date(), name: "Salmon poke bowl", calories: 540),
        ]
        var h = HabitDay(); h.water = 5; h.steps = true; h.bloat = 2
        s.today = h
    }
}
