import Foundation

/// On-device adaptive coach. Builds the personal plan from the quiz, creates a
/// fresh "Today's Pilates" every day and adapts to feedback.
@MainActor
enum PlanEngine {

    struct FlowOptions {
        var minutes: Int
        var focus: Focus
        var equipment: Set<Equipment>
        var music: String
    }

    /// Recommended program for the quiz answers.
    static func recommendedProgram(for q: QuizAnswers) -> Program {
        switch q.goal {
        case .flatBelly, .loseWeight: return ProgramCatalog.bellyReset
        case .splits: return ProgramCatalog.frontSplits
        case .posture: return ProgramCatalog.straightBack
        case .slimLook:
            switch q.focus {
            case .legs, .glutes: return ProgramCatalog.slimLegs
            case .back: return ProgramCatalog.straightBack
            default: return ProgramCatalog.smallWaist
            }
        }
    }

    static func effectiveLevel(_ store: UserStore) -> Level {
        let raw = store.quiz.level.rawValue + (store.difficultyOffset >= 2 ? 1 : 0) - (store.difficultyOffset <= -2 ? 1 : 0)
        return Level(rawValue: min(3, max(1, raw))) ?? .beginner
    }

    /// Deterministic per-day session so it stays the same all day but is new tomorrow.
    static func todaysSession(store: UserStore, date: Date = Date()) -> Workout {
        let q = store.quiz
        let opts = FlowOptions(minutes: q.minutes, focus: q.focus, equipment: q.equipment.union([.mat]), music: "Soft piano")
        let seed = (UserStore.key(date) + q.goal.rawValue).unicodeScalars.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1.value)) &* 1099511628211 }
        var w = buildFlow(opts, store: store, seed: seed)
        w.id = "daily-\(UserStore.key(date))"
        w.title = L("Today's Pilates")
        return w
    }

    /// Flow builder: chains moves into one smooth flow for the chosen time / focus.
    static func buildFlow(_ o: FlowOptions, store: UserStore, seed: UInt64 = UInt64.random(in: 0...UInt64.max)) -> Workout {
        var rng = SeededRNG(seed: seed)
        let level = effectiveLevel(store)
        let avoidBack = store.avoidBackRisk || store.quiz.injuries.contains(.lowerBack)
        let avoidKnees = store.quiz.injuries.contains(.knees)

        var pool = ExerciseLibrary.all.filter { ex in
            ex.level <= level && o.equipment.contains(ex.equipment)
            && !(avoidBack && ex.risksBack)
            && !(avoidKnees && ["squat", "wallsit", "frog", "pigeon"].contains(ex.id))
        }
        let focused = pool.filter { $0.focus.contains(o.focus) }
        let warm = ["catcow", "pelvictilt", "wallrollup"].filter { id in pool.contains { $0.id == id } }
        let cool = ["childpose", "butterfly", "saw"].filter { id in pool.contains { $0.id == id } }
        pool.shuffle(using: &rng)

        var ids: [String] = []
        if let w = warm.randomElement(using: &rng) { ids.append(w) }
        let targetSeconds = o.minutes * 60
        var main = focused.shuffled(using: &rng) + pool
        var total = 0
        var guardCount = 0
        while total < targetSeconds - 90 && !main.isEmpty && guardCount < 200 {
            guardCount += 1
            let ex = main.removeFirst()
            if ids.last == ex.id { if main.isEmpty { main = pool }; continue }
            ids.append(ex.id)
            total += ex.seconds + 10
            if main.isEmpty { main = focused.isEmpty ? pool : focused }
        }
        if let c = cool.randomElement(using: &rng) { ids.append(c) }

        return Workout(id: "flow-\(seed)", title: L("My Flow"),
                       subtitle: "\(o.focus.title) · \(o.music)", exerciseIds: ids)
    }

    static func apply(feedback: DayFeedback?, to store: UserStore) {
        switch feedback {
        case .tooEasy: store.difficultyOffset = min(3, store.difficultyOffset + 1)
        case .tooHard: store.difficultyOffset = max(-2, store.difficultyOffset - 1)
        case .backHurts: store.avoidBackRisk = true
        default: break
        }
    }

    /// Suggests a routine from today's bloat level (1 = flat, 5 = very bloated).
    static func bloatSuggestion(level: Int) -> (text: String, workout: Workout) {
        let debloat = ProgramCatalog.library.first { $0.id == "debloat8" }!
        let core = ProgramCatalog.library.first { $0.id == "mat10" }!
        switch level {
        case 4...5: return (L("Feeling puffy? Try this gentle de-bloat flow, 8 min. Sip warm water and skip intense crunches today."), debloat)
        case 3: return (L("A little bloated. Start with the de-bloat flow, then a light walk."), debloat)
        default: return (L("You feel light today. Perfect day for a core session!"), core)
        }
    }
}

struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return state
    }
}
