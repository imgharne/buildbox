import Foundation

enum Equipment: String, CaseIterable, Codable, Identifiable {
    case mat, wall, chair, ball, ankleWeights
    var id: String { rawValue }
    var title: String {
        switch self {
        case .mat: return L("Mat")
        case .wall: return L("Wall")
        case .chair: return L("Chair")
        case .ball: return L("Small ball")
        case .ankleWeights: return L("Ankle weights")
        }
    }
    var icon: String {
        switch self {
        case .mat: return "rectangle.portrait"
        case .wall: return "square.split.1x2"
        case .chair: return "chair"
        case .ball: return "circle.circle"
        case .ankleWeights: return "scalemass"
        }
    }
}

enum Level: Int, CaseIterable, Codable, Identifiable, Comparable {
    case beginner = 1, intermediate, advanced
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .beginner: return L("Beginner")
        case .intermediate: return L("Intermediate")
        case .advanced: return L("Advanced")
        }
    }
    static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
}

enum Focus: String, CaseIterable, Codable, Identifiable {
    case belly, legs, back, glutes, arms, flexibility, fullBody
    var id: String { rawValue }
    var title: String {
        switch self {
        case .belly: return L("Belly & core")
        case .legs: return L("Slim legs")
        case .back: return L("Straight back")
        case .glutes: return L("Glutes")
        case .arms: return L("Arms")
        case .flexibility: return L("Flexibility")
        case .fullBody: return L("Full body")
        }
    }
    var icon: String {
        switch self {
        case .belly: return "circle.dashed"
        case .legs: return "figure.walk"
        case .back: return "figure.stand"
        case .glutes: return "figure.cross.training"
        case .arms: return "figure.arms.open"
        case .flexibility: return "figure.flexibility"
        case .fullBody: return "figure.pilates"
        }
    }
}

/// Movements the on-device form coach can analyse.
enum CoachableMove: String, Codable { case bridge, squat, legLift, none }

struct Exercise: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let focus: [Focus]
    let equipment: Equipment
    let level: Level
    let seconds: Int
    let cue: String
    let icon: String
    var risksBack: Bool = false
    var coach: CoachableMove = .none

    var localizedName: String { L(name) }
    var localizedCue: String { L(cue) }
}

enum ExerciseLibrary {
    static let all: [Exercise] = [
        // Mat – core
        Exercise(id: "hundred", name: "The Hundred", focus: [.belly], equipment: .mat, level: .beginner, seconds: 60, cue: "Pump your arms and breathe in for five, out for five.", icon: "figure.core.training", risksBack: true),
        Exercise(id: "rollup", name: "Roll Up", focus: [.belly, .flexibility], equipment: .mat, level: .intermediate, seconds: 45, cue: "Peel your spine off the mat one vertebra at a time.", icon: "figure.core.training", risksBack: true),
        Exercise(id: "deadbug", name: "Dead Bug", focus: [.belly], equipment: .mat, level: .beginner, seconds: 45, cue: "Keep your lower back pressed into the mat.", icon: "figure.core.training"),
        Exercise(id: "singleleg", name: "Single Leg Stretch", focus: [.belly], equipment: .mat, level: .beginner, seconds: 45, cue: "Lift your chest and switch legs smoothly.", icon: "figure.core.training"),
        Exercise(id: "criss", name: "Criss Cross", focus: [.belly], equipment: .mat, level: .intermediate, seconds: 45, cue: "Rotate from your ribs, not your neck.", icon: "figure.core.training"),
        Exercise(id: "toetaps", name: "Toe Taps", focus: [.belly], equipment: .mat, level: .beginner, seconds: 40, cue: "Tap one toe down while keeping your belly flat.", icon: "figure.core.training"),
        Exercise(id: "plank", name: "Forearm Plank", focus: [.belly, .arms, .fullBody], equipment: .mat, level: .beginner, seconds: 40, cue: "Long line from head to heels, belly button in.", icon: "figure.strengthtraining.functional"),
        Exercise(id: "sideplank", name: "Side Plank Dips", focus: [.belly], equipment: .mat, level: .intermediate, seconds: 40, cue: "Lift your hips high and lower slowly.", icon: "figure.strengthtraining.functional"),
        Exercise(id: "teaser", name: "Teaser", focus: [.belly], equipment: .mat, level: .advanced, seconds: 40, cue: "Balance on your sit bones and reach long.", icon: "figure.core.training", risksBack: true),
        Exercise(id: "swimming", name: "Swimming", focus: [.back, .glutes], equipment: .mat, level: .beginner, seconds: 40, cue: "Lengthen through your fingertips and toes.", icon: "figure.pool.swim"),
        Exercise(id: "swan", name: "Swan Prep", focus: [.back], equipment: .mat, level: .beginner, seconds: 40, cue: "Open your chest, shoulders away from ears.", icon: "figure.yoga"),
        Exercise(id: "catcow", name: "Cat Cow Flow", focus: [.back, .flexibility], equipment: .mat, level: .beginner, seconds: 45, cue: "Move with your breath, slow and soft.", icon: "figure.yoga"),
        Exercise(id: "bridge", name: "Glute Bridge", focus: [.glutes, .back], equipment: .mat, level: .beginner, seconds: 45, cue: "Lift your hips higher and squeeze at the top.", icon: "figure.cross.training", coach: .bridge),
        Exercise(id: "sidekick", name: "Side Kick Series", focus: [.legs, .glutes], equipment: .mat, level: .beginner, seconds: 50, cue: "Keep your hips stacked and kick with control.", icon: "figure.martial.arts"),
        Exercise(id: "clam", name: "Clamshells", focus: [.glutes, .legs], equipment: .mat, level: .beginner, seconds: 45, cue: "Open your knee without rolling your hips back.", icon: "figure.cooldown"),
        Exercise(id: "innerthigh", name: "Inner Thigh Lifts", focus: [.legs], equipment: .mat, level: .beginner, seconds: 45, cue: "Small, controlled lifts for long, lean legs.", icon: "figure.cooldown", coach: .legLift),
        Exercise(id: "legcircles", name: "Leg Circles", focus: [.legs, .belly], equipment: .mat, level: .beginner, seconds: 45, cue: "Draw small circles, keep your pelvis still.", icon: "figure.cooldown"),
        Exercise(id: "pushup", name: "Pilates Push Up", focus: [.arms, .fullBody], equipment: .mat, level: .intermediate, seconds: 40, cue: "Elbows hug your ribs as you lower.", icon: "figure.strengthtraining.functional"),
        Exercise(id: "saw", name: "Spine Twist Saw", focus: [.flexibility, .back], equipment: .mat, level: .beginner, seconds: 40, cue: "Sit tall, twist and reach past your little toe.", icon: "figure.flexibility"),
        Exercise(id: "pelvictilt", name: "Pelvic Tilts", focus: [.belly, .back], equipment: .mat, level: .beginner, seconds: 40, cue: "Gently flatten and arch your lower back.", icon: "figure.mind.and.body"),
        Exercise(id: "vacuum", name: "Stomach Vacuum Breath", focus: [.belly], equipment: .mat, level: .beginner, seconds: 40, cue: "Exhale fully and draw your belly toward your spine.", icon: "wind"),
        Exercise(id: "childpose", name: "Child's Pose", focus: [.flexibility, .back], equipment: .mat, level: .beginner, seconds: 45, cue: "Sink your hips back and breathe into your back.", icon: "figure.mind.and.body"),
        Exercise(id: "squat", name: "Pilates Squat Pulse", focus: [.legs, .glutes], equipment: .mat, level: .beginner, seconds: 45, cue: "Sit back, chest proud, pulse gently.", icon: "figure.strengthtraining.traditional", coach: .squat),
        // Wall
        Exercise(id: "wallsit", name: "Wall Sit Hold", focus: [.legs, .glutes], equipment: .wall, level: .beginner, seconds: 45, cue: "Press your whole back into the wall.", icon: "figure.strengthtraining.traditional"),
        Exercise(id: "wallbridge", name: "Wall Bridge March", focus: [.glutes, .belly], equipment: .wall, level: .intermediate, seconds: 45, cue: "Feet on the wall, hips high, march slowly.", icon: "figure.cross.training", coach: .bridge),
        Exercise(id: "wallrollup", name: "Wall Roll Down", focus: [.back, .flexibility], equipment: .wall, level: .beginner, seconds: 45, cue: "Roll down the wall one vertebra at a time.", icon: "figure.yoga"),
        Exercise(id: "wallangels", name: "Wall Angels", focus: [.back, .arms], equipment: .wall, level: .beginner, seconds: 40, cue: "Slide your arms up while keeping contact with the wall.", icon: "figure.arms.open"),
        Exercise(id: "walllegs", name: "Wall Leg Slides", focus: [.legs, .flexibility], equipment: .wall, level: .beginner, seconds: 45, cue: "Let gravity open your legs into a wide V.", icon: "figure.flexibility"),
        Exercise(id: "wallplank", name: "Wall Plank Walk", focus: [.belly, .arms], equipment: .wall, level: .advanced, seconds: 40, cue: "Walk your feet up the wall, belly tight.", icon: "figure.strengthtraining.functional"),
        Exercise(id: "wallcalf", name: "Wall Calf Raises", focus: [.legs], equipment: .wall, level: .beginner, seconds: 40, cue: "Rise up tall, lower slowly.", icon: "figure.walk"),
        // Chair / ball / weights
        Exercise(id: "chairtuck", name: "Seated Knee Tucks", focus: [.belly], equipment: .chair, level: .beginner, seconds: 40, cue: "Lean back slightly and draw your knees in.", icon: "chair"),
        Exercise(id: "chairleg", name: "Chair Leg Extensions", focus: [.legs], equipment: .chair, level: .beginner, seconds: 40, cue: "Extend your leg long and point your toes.", icon: "chair"),
        Exercise(id: "ballsqueeze", name: "Ball Squeeze Bridge", focus: [.legs, .glutes], equipment: .ball, level: .beginner, seconds: 45, cue: "Squeeze the ball between your knees as you lift.", icon: "circle.circle", coach: .bridge),
        Exercise(id: "ballcrunch", name: "Ball Ab Curls", focus: [.belly], equipment: .ball, level: .beginner, seconds: 40, cue: "Ball under your lower back, curl up softly.", icon: "circle.circle"),
        Exercise(id: "weightkick", name: "Weighted Donkey Kicks", focus: [.glutes], equipment: .ankleWeights, level: .intermediate, seconds: 45, cue: "Press your heel toward the ceiling.", icon: "scalemass"),
        Exercise(id: "weightlift", name: "Weighted Side Leg Lifts", focus: [.legs], equipment: .ankleWeights, level: .intermediate, seconds: 45, cue: "Lift slowly, lower even slower.", icon: "scalemass", coach: .legLift),
        // Splits
        Exercise(id: "lunge", name: "Low Lunge Hip Opener", focus: [.flexibility, .legs], equipment: .mat, level: .beginner, seconds: 60, cue: "Sink your hips forward and breathe.", icon: "figure.flexibility"),
        Exercise(id: "halfsplit", name: "Half Split Stretch", focus: [.flexibility], equipment: .mat, level: .beginner, seconds: 60, cue: "Flex your front foot and fold over your leg.", icon: "figure.flexibility"),
        Exercise(id: "pigeon", name: "Pigeon Pose", focus: [.flexibility, .glutes], equipment: .mat, level: .intermediate, seconds: 60, cue: "Square your hips and relax into the stretch.", icon: "figure.flexibility"),
        Exercise(id: "frog", name: "Frog Stretch", focus: [.flexibility], equipment: .mat, level: .intermediate, seconds: 60, cue: "Widen your knees slowly, keep your back flat.", icon: "figure.flexibility"),
        Exercise(id: "straddle", name: "Straddle Fold", focus: [.flexibility, .legs], equipment: .mat, level: .beginner, seconds: 60, cue: "Hinge at your hips, long spine.", icon: "figure.flexibility"),
        Exercise(id: "splithold", name: "Supported Split Hold", focus: [.flexibility], equipment: .mat, level: .advanced, seconds: 60, cue: "Use blocks or books, never force it.", icon: "figure.flexibility"),
        Exercise(id: "butterfly", name: "Butterfly Stretch", focus: [.flexibility, .legs], equipment: .mat, level: .beginner, seconds: 45, cue: "Soles together, let your knees float down.", icon: "figure.mind.and.body"),
    ]

    static func byId(_ id: String) -> Exercise? { all.first { $0.id == id } }
}
