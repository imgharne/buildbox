import Foundation
import SwiftUI

/// A playable session: an ordered list of moves.
struct Workout: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var exerciseIds: [String]
    var restSeconds: Int = 10
    var isPremium: Bool = false

    var exercises: [Exercise] { exerciseIds.compactMap(ExerciseLibrary.byId) }
    var totalSeconds: Int { exercises.reduce(0) { $0 + $1.seconds + restSeconds } }
    var minutes: Int { max(1, Int((Double(totalSeconds) / 60).rounded())) }
    var equipment: Set<Equipment> { Set(exercises.map(\.equipment)) }
    var level: Level { exercises.map(\.level).max() ?? .beginner }
    var focus: Set<Focus> { Set(exercises.flatMap(\.focus)) }
}

enum ProgramStyle: String, Codable { case belly, asian, splits, classic }

struct Program: Identifiable, Hashable {
    let id: String
    let title: String
    let tagline: String
    let style: ProgramStyle
    let days: Int
    let icon: String
    let colors: [Color]
    let dayBuilder: (Int) -> Workout   // day index 0...days-1
    /// Free users get the first week of every program.
    let freeDays: Int = 7

    func workout(day: Int) -> Workout {
        var w = dayBuilder(day)
        w.isPremium = day >= freeDays
        return w
    }

    static func == (a: Program, b: Program) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

enum ProgramCatalog {
    static func rotate(_ pool: [String], day: Int, count: Int) -> [String] {
        (0..<count).map { pool[(day * 3 + $0) % pool.count] }
    }

    static let bellyReset = Program(
        id: "belly-reset", title: "28-Day Belly Reset", tagline: "Flat belly core pilates + daily habits",
        style: .belly, days: 28, icon: "sparkles", colors: [Theme.rose, Theme.peach]
    ) { day in
        let pool = ["hundred", "deadbug", "singleleg", "toetaps", "plank", "criss", "pelvictilt", "vacuum", "sideplank", "legcircles", "ballcrunch", "rollup"]
        let count = day < 7 ? 6 : (day < 21 ? 8 : 10)
        return Workout(id: "belly-\(day)", title: String(format: L("Belly Reset · Day %d"), day + 1),
                       subtitle: L("Core strength & de-bloat"),
                       exerciseIds: ProgramCatalog.rotate(pool, day: day, count: count) + ["childpose"])
    }

    static func asian(_ id: String, _ title: String, _ tagline: String, _ icon: String, _ pool: [String], _ colors: [Color]) -> Program {
        Program(id: id, title: title, tagline: tagline, style: .asian, days: 21, icon: icon, colors: colors) { day in
            Workout(id: "\(id)-\(day)", title: "\(L(title)) · \(String(format: L("Day %d"), day + 1))",
                    subtitle: L("Asian pilates · low impact · 10–15 min"),
                    exerciseIds: ProgramCatalog.rotate(pool, day: day, count: 7), restSeconds: 8)
        }
    }

    static let slimLegs = asian("slim-legs", "Slim Legs", "Long & lean, no bulk", "figure.walk",
        ["innerthigh", "sidekick", "clam", "legcircles", "walllegs", "wallcalf", "butterfly", "squat"], [Theme.lavender, Theme.blush])
    static let straightBack = asian("straight-back", "Straight Back", "Posture & open chest", "figure.stand",
        ["wallangels", "swan", "swimming", "catcow", "wallrollup", "saw", "childpose"], [Theme.mint, Theme.lavender])
    static let smallWaist = asian("small-waist", "Small Waist", "Gentle obliques & vacuum breath", "hourglass",
        ["vacuum", "criss", "sideplank", "saw", "toetaps", "deadbug", "pelvictilt"], [Theme.peach, Theme.rose])
    static let morningGlow = asian("morning-glow", "Morning Glow Stretch", "Wake up soft & bright", "sun.max",
        ["catcow", "childpose", "saw", "butterfly", "lunge", "wallrollup", "straddle"], [Theme.peach, Theme.mint])

    static func splits(_ id: String, _ title: String, _ main: [String]) -> Program {
        Program(id: id, title: title, tagline: "How to do the splits in 30 days", style: .splits, days: 30,
                icon: "figure.flexibility", colors: [Theme.lavender, Theme.rose]) { day in
            let stage = day < 10 ? 0 : (day < 20 ? 1 : 2)
            var ids = ["catcow", "lunge", "butterfly"] + main
            if stage >= 1 { ids += ["pigeon"] }
            if stage == 2 { ids += ["splithold"] }
            return Workout(id: "\(id)-\(day)", title: "\(L(title)) · \(String(format: L("Day %d"), day + 1))",
                           subtitle: L("10-minute daily stretch"), exerciseIds: ids, restSeconds: 5)
        }
    }

    static let frontSplits = splits("front-splits", "Front Splits Journey", ["halfsplit", "lunge", "halfsplit"])
    static let middleSplits = splits("middle-splits", "Middle Splits Journey", ["frog", "straddle", "walllegs"])

    static let all: [Program] = [bellyReset, slimLegs, straightBack, smallWaist, morningGlow, frontSplits, middleSplits]
    static func byId(_ id: String) -> Program? { all.first { $0.id == id } }

    /// Short standalone sessions for the Mat / Wall / Home library.
    static let library: [Workout] = {
        var out: [Workout] = []
        func add(_ id: String, _ t: String, _ s: String, _ ids: [String], premium: Bool = false) {
            out.append(Workout(id: id, title: t, subtitle: s, exerciseIds: ids, isPremium: premium))
        }
        add("debloat8", "De-bloat Flow", "Gentle belly relief", ["catcow", "pelvictilt", "vacuum", "childpose", "saw", "butterfly"])
        add("mat5", "5-Min Mat Core", "Quick belly burn", ["hundred", "deadbug", "toetaps", "plank", "childpose"])
        add("mat10", "10-Min Mat Pilates", "Classic mat sequence", ["hundred", "rollup", "singleleg", "criss", "swimming", "bridge", "sidekick", "plank", "childpose"])
        add("wall10", "Wall Pilates Sculpt", "Wall pilates for beginners", ["wallsit", "wallbridge", "wallangels", "walllegs", "wallcalf", "wallrollup", "wallsit", "walllegs"])
        add("wall20", "20-Min Wall Pilates Burn", "Full body on the wall", ["wallsit", "wallbridge", "wallplank", "wallangels", "walllegs", "wallcalf", "wallrollup", "wallbridge", "wallsit", "walllegs", "wallangels", "wallplank", "childpose", "wallrollup", "walllegs", "wallcalf", "wallsit", "childpose"], premium: true)
        add("chair10", "Chair Pilates", "Pilates at home or the office", ["chairtuck", "chairleg", "wallsit", "chairtuck", "chairleg", "wallangels", "catcow", "saw"])
        add("ball10", "Small Ball Toning", "Inner thighs & core", ["ballsqueeze", "ballcrunch", "innerthigh", "ballsqueeze", "ballcrunch", "deadbug", "clam", "childpose"], premium: true)
        add("weights20", "Ankle Weight Booty", "Glutes & legs", ["weightkick", "weightlift", "clam", "sidekick", "bridge", "weightkick", "weightlift", "squat", "innerthigh", "bridge", "weightkick", "weightlift", "clam", "sidekick", "squat", "childpose", "butterfly"], premium: true)
        add("full30", "30-Min Full Body Pilates", "Home pilates, full class", ["hundred", "rollup", "singleleg", "criss", "teaser", "plank", "sideplank", "pushup", "swimming", "swan", "bridge", "sidekick", "clam", "innerthigh", "legcircles", "squat", "wallsit", "wallbridge", "wallangels", "saw", "catcow", "pigeon", "butterfly", "straddle", "childpose", "deadbug", "toetaps", "plank", "bridge", "childpose", "saw", "childpose"], premium: true)
        add("adv20", "Advanced Core Challenge", "For strong pilates girls", ["teaser", "rollup", "criss", "sideplank", "wallplank", "pushup", "hundred", "teaser", "sideplank", "criss", "plank", "rollup", "deadbug", "teaser", "plank", "sideplank", "childpose"], premium: true)
        return out
    }()
}
