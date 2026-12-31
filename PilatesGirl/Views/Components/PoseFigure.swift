import SwiftUI

/// Animated side-view human figure that demonstrates each exercise.
/// Every move is two key poses; the figure flows between them at breathing pace.
struct Pose {
    var hip: CGPoint            // in a 1×1 box, y down
    var torso: Double           // direction hip → shoulders (0 = up, 90 = right, 180 = down, 270 = left)
    var head: Double = 0        // extra neck tilt relative to torso
    var arm: (Double, Double)   // near arm: upper, fore (absolute angles)
    var arm2: (Double, Double)  // far arm
    var leg: (Double, Double)   // near leg: thigh, shin
    var leg2: (Double, Double)  // far leg

    static func mix(_ a: Pose, _ b: Pose, _ t: Double) -> Pose {
        func m(_ x: Double, _ y: Double) -> Double { x + (y - x) * t }
        func p(_ x: (Double, Double), _ y: (Double, Double)) -> (Double, Double) { (m(x.0, y.0), m(x.1, y.1)) }
        return Pose(hip: CGPoint(x: m(a.hip.x, b.hip.x), y: m(a.hip.y, b.hip.y)),
                    torso: m(a.torso, b.torso), head: m(a.head, b.head),
                    arm: p(a.arm, b.arm), arm2: p(a.arm2, b.arm2),
                    leg: p(a.leg, b.leg), leg2: p(a.leg2, b.leg2))
    }
}

enum Prop { case none, wall, chair, ball }

struct Motion {
    let a: Pose
    let b: Pose
    var period: Double = 3.2
    var prop: Prop = .none
}

enum MotionLibrary {
    private static let floorY = 0.86
    private static func lie(_ x: Double = 0.58) -> CGPoint { CGPoint(x: x, y: floorY - 0.035) }

    // Supine base: head to the left, legs to the right.
    private static let supine = Pose(hip: lie(), torso: 270, arm: (100, 100), arm2: (100, 100), leg: (90, 90), leg2: (90, 90))
    private static let stand = Pose(hip: CGPoint(x: 0.5, y: 0.47), torso: 0, arm: (175, 180), arm2: (185, 180), leg: (180, 180), leg2: (180, 180))

    static func motion(for ex: Exercise) -> Motion {
        let prop: Prop = ex.equipment == .wall ? .wall : ex.equipment == .chair ? .chair : ex.equipment == .ball ? .ball : .none
        var m = base(ex.id)
        if m.prop == .none { m = Motion(a: m.a, b: m.b, period: m.period, prop: prop) }
        return m
    }

    private static func base(_ id: String) -> Motion {
        var s = supine
        switch id {
        case "hundred":
            s.torso = 285; s.head = 15; s.leg = (50, 50); s.leg2 = (50, 50)
            var b = s; s.arm = (78, 78); s.arm2 = (82, 82); b.arm = (98, 98); b.arm2 = (102, 102)
            return Motion(a: s, b: b, period: 1.2)
        case "rollup", "wallrollup":
            if id == "wallrollup" {
                var a = stand; a.hip.x = 0.34; a.arm = (180, 180); a.arm2 = (180, 180)
                var b = a; b.torso = 120; b.head = 30; b.arm = (170, 170); b.arm2 = (170, 170)
                return Motion(a: a, b: b, period: 4, prop: .wall)
            }
            var a = s; a.arm = (265, 265); a.arm2 = (265, 265)
            var b = s; b.torso = 25; b.head = 20; b.arm = (75, 80); b.arm2 = (75, 80)
            return Motion(a: a, b: b, period: 4.5)
        case "deadbug", "toetaps", "singleleg", "criss", "ballcrunch", "legcircles":
            var a = s; a.leg = (0, 90); a.leg2 = (0, 90); a.arm = (0, 0); a.arm2 = (0, 0)
            if id == "criss" || id == "singleleg" || id == "ballcrunch" { a.torso = 290; a.head = 15; a.arm = (300, 40); a.arm2 = (300, 40) }
            var b = a
            switch id {
            case "deadbug": b.leg = (75, 75); b.arm2 = (275, 275)
            case "toetaps": b.leg = (40, 150)
            case "legcircles": a.leg = (20, 20); a.leg2 = (90, 90); b.leg = (55, 55); b.leg2 = (90, 90)
            case "ballcrunch": a.torso = 275; b.torso = 300; b.head = 20; a.leg = (30, 150); a.leg2 = (30, 150); b.leg = a.leg; b.leg2 = a.leg2
            default: b.leg = (70, 70); b.leg2 = (-10, 90); if id == "criss" { b.torso = 300 }
            }
            return Motion(a: a, b: b)
        case "teaser":
            var a = s; a.torso = 300; a.leg = (60, 60); a.leg2 = (60, 60); a.arm = (60, 60); a.arm2 = (60, 60)
            var b = a; b.torso = 330; b.leg = (40, 40); b.leg2 = (40, 40); b.arm = (50, 50); b.arm2 = (50, 50)
            return Motion(a: a, b: b, period: 4)
        case "plank", "sideplank", "pushup", "wallplank":
            let hip = CGPoint(x: 0.5, y: 0.66)
            var a = Pose(hip: hip, torso: 78, arm: (180, 90), arm2: (180, 90), leg: (258, 258), leg2: (258, 258))
            if id == "pushup" { a.torso = 72; a.arm = (180, 180); a.arm2 = (180, 180); a.hip.y = 0.6; a.leg = (252, 252); a.leg2 = (252, 252) }
            var b = a
            switch id {
            case "pushup": b.torso = 82; b.hip.y = 0.7; b.arm = (215, 150); b.arm2 = (215, 150); b.leg = (262, 262); b.leg2 = (262, 262)
            case "sideplank": b.hip.y = 0.74; b.torso = 88
            case "wallplank": b.leg = (284, 284); b.leg2 = (280, 280); b.torso = 74; b.hip.y = 0.6
            default: b.hip.y = 0.62; b.torso = 72; b.leg = (254, 254); b.leg2 = (254, 254)
            }
            return Motion(a: a, b: b, period: 3.5, prop: id == "wallplank" ? .wall : .none)
        case "swimming", "swan":
            let hip = CGPoint(x: 0.42, y: floorY - 0.035)
            var a = Pose(hip: hip, torso: 90, arm: (90, 90), arm2: (90, 90), leg: (270, 270), leg2: (270, 270))
            var b = a
            if id == "swan" { a.arm = (180, 90); a.arm2 = (180, 90); b = a; b.torso = 60; b.head = -15; b.arm = (160, 160); b.arm2 = (160, 160) }
            else { a.arm = (80, 80); a.arm2 = (95, 95); a.leg = (272, 272); a.leg2 = (262, 262)
                   b.arm = (95, 95); b.arm2 = (80, 80); b.leg = (262, 262); b.leg2 = (272, 272) }
            return Motion(a: a, b: b, period: id == "swan" ? 4 : 1.4)
        case "catcow", "childpose":
            let hip = CGPoint(x: 0.36, y: 0.58)
            let a = Pose(hip: hip, torso: 100, head: -20, arm: (180, 180), arm2: (180, 180), leg: (180, 270), leg2: (180, 270))
            var b = a; b.torso = 80; b.head = 35
            if id == "childpose" {
                var c = a; c.hip = CGPoint(x: 0.3, y: 0.77); c.torso = 100; c.head = 10; c.leg = (120, 270); c.leg2 = (120, 270); c.arm = (93, 93); c.arm2 = (95, 95)
                var d = c; d.torso = 105; d.hip.y = 0.775
                return Motion(a: c, b: d, period: 5)
            }
            return Motion(a: a, b: b, period: 4.5)
        case "bridge", "wallbridge", "ballsqueeze":
            var a = s; a.leg = (30, 150); a.leg2 = (30, 150); a.arm = (95, 95); a.arm2 = (95, 95)
            var b = a; b.hip.y = 0.68; b.torso = 250; b.leg = (65, 165); b.leg2 = (65, 165)
            if id == "wallbridge" { a.leg = (45, 90); a.leg2 = (45, 90); b.leg = (80, 40); b.leg2 = (80, 120) }
            return Motion(a: a, b: b, period: 3, prop: id == "wallbridge" ? .wall : .none)
        case "sidekick", "innerthigh", "weightlift":
            var a = s; a.arm = (270, 0); a.arm2 = (100, 100)
            var b = a
            if id == "sidekick" { b.leg2 = (55, 55) } else { b.leg2 = (70, 70) }
            return Motion(a: a, b: b, period: 2.4)
        case "clam":
            var a = s; a.leg = (60, 150); a.leg2 = (60, 150)
            var b = a; b.leg2 = (25, 150)
            return Motion(a: a, b: b, period: 2.4)
        case "squat", "wallsit", "wallcalf", "wallangels":
            var a = stand; a.arm = (90, 90); a.arm2 = (90, 90)
            var b = a; b.hip = CGPoint(x: 0.44, y: 0.6); b.torso = 25; b.leg = (95, 180); b.leg2 = (95, 180)
            switch id {
            case "wallsit":
                a.hip.x = 0.36; a.arm = (180, 180); a.arm2 = (180, 180); b = a
                a.hip.y = 0.64; a.torso = 0; a.leg = (90, 180); a.leg2 = (90, 180)
                b = a; b.hip.y = 0.62
                return Motion(a: a, b: b, period: 4, prop: .wall)
            case "wallcalf":
                a.hip.x = 0.45; a.arm = (75, 160); a.arm2 = (80, 160); b = a; b.hip.y = 0.43
                return Motion(a: a, b: b, period: 2, prop: .wall)
            case "wallangels":
                a.hip.x = 0.3; a.arm = (90, 0); a.arm2 = (95, 5); b = a; b.arm = (25, 10); b.arm2 = (30, 15)
                return Motion(a: a, b: b, period: 3.5, prop: .wall)
            default: return Motion(a: a, b: b, period: 2.2)
            }
        case "saw", "straddle", "butterfly", "halfsplit":
            let hip = CGPoint(x: 0.4, y: floorY - 0.035)
            var a = Pose(hip: hip, torso: 0, arm: (90, 90), arm2: (90, 90), leg: (90, 90), leg2: (90, 90))
            if id == "butterfly" { a.leg = (60, 125); a.leg2 = (60, 125); a.arm = (150, 120); a.arm2 = (150, 120) }
            if id == "saw" { a.arm = (90, 90); a.arm2 = (270, 270) }
            var b = a; b.torso = id == "butterfly" ? 30 : 60; b.head = 15
            if id == "saw" { b.arm = (120, 110); b.arm2 = (300, 300) }
            if id == "halfsplit" { a.hip.y = 0.68; a.torso = 8; a.leg = (115, 115); a.leg2 = (180, 270); a.arm = (180, 180); a.arm2 = (180, 180)
                b = a; b.torso = 60; b.arm = (140, 150); b.arm2 = (145, 155) }
            return Motion(a: a, b: b, period: 5)
        case "lunge", "pigeon", "frog", "splithold":
            var a = Pose(hip: CGPoint(x: 0.47, y: 0.62), torso: 0, arm: (180, 180), arm2: (180, 180), leg: (95, 180), leg2: (230, 265))
            if id == "frog" { a = Pose(hip: CGPoint(x: 0.4, y: 0.66), torso: 85, arm: (180, 90), arm2: (180, 90), leg: (180, 270), leg2: (180, 270)) }
            if id == "pigeon" { a = Pose(hip: CGPoint(x: 0.5, y: 0.76), torso: 5, arm: (170, 180), arm2: (170, 180), leg: (110, 230), leg2: (265, 268)) }
            if id == "splithold" { a = Pose(hip: CGPoint(x: 0.5, y: 0.8), torso: 0, arm: (165, 180), arm2: (195, 180), leg: (92, 92), leg2: (268, 268)) }
            var b = a
            switch id {
            case "frog": b.hip.x = 0.33; b.torso = 95
            case "pigeon": b.torso = 60; b.arm = (100, 100); b.arm2 = (100, 100)
            case "splithold": b.hip.y = 0.83; b.arm = (0, 0); b.arm2 = (0, 0)
            default: b.hip = CGPoint(x: 0.52, y: 0.68); b.leg = (110, 180); b.arm = (0, 0); b.arm2 = (0, 0)
            }
            return Motion(a: a, b: b, period: 5)
        case "walllegs":
            let a = Pose(hip: CGPoint(x: 0.17, y: floorY - 0.035), torso: 90, arm: (120, 120), arm2: (120, 120), leg: (3, 3), leg2: (3, 3))
            var b = a; b.leg = (25, 25); b.leg2 = (345, 345)
            return Motion(a: a, b: b, period: 5, prop: .wall)
        case "chairtuck", "chairleg":
            var a = Pose(hip: CGPoint(x: 0.42, y: 0.55), torso: 345, arm: (190, 190), arm2: (190, 190), leg: (90, 180), leg2: (90, 180))
            var b = a
            if id == "chairtuck" { a.leg = (75, 160); a.leg2 = (75, 160); b.leg = (35, 140); b.leg2 = (35, 140); b.torso = 335 }
            else { a.torso = 0; b = a; b.leg = (80, 85) }
            return Motion(a: a, b: b, period: 2.6, prop: .chair)
        case "weightkick":
            let a = Pose(hip: CGPoint(x: 0.36, y: 0.58), torso: 90, arm: (180, 180), arm2: (180, 180), leg: (180, 270), leg2: (180, 270))
            var b = a; b.leg2 = (260, 350)
            return Motion(a: a, b: b, period: 2.2)
        default: // pelvictilt, vacuum and anything new: breathing on the back with knees bent
            var a = s; a.leg = (30, 150); a.leg2 = (30, 150)
            var b = a; b.hip.y -= 0.012; b.torso = 268
            return Motion(a: a, b: b, period: 4)
        }
    }
}

struct PoseFigure: View {
    let motion: Motion
    var paused = false
    var color: Color = Theme.deepRose
    var fixedPhase: Double? = nil

    var body: some View {
        TimelineView(.animation(paused: paused || fixedPhase != nil)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let phase = fixedPhase ?? (1 - cos(2 * .pi * t / motion.period)) / 2   // ease in-out ping-pong
            Canvas { ctx, size in draw(ctx, size, Pose.mix(motion.a, motion.b, phase)) }
        }
        .accessibilityHidden(true)
    }

    private func dir(_ a: Double) -> CGVector { CGVector(dx: sin(a * .pi / 180), dy: -cos(a * .pi / 180)) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ p: Pose) {
        let s = min(size.width, size.height)
        let ox = (size.width - s) / 2, oy = (size.height - s) / 2
        func pt(_ u: CGPoint) -> CGPoint { CGPoint(x: ox + u.x * s, y: oy + u.y * s) }
        func step(_ from: CGPoint, _ ang: Double, _ len: Double) -> CGPoint {
            let d = dir(ang); return CGPoint(x: from.x + d.dx * len, y: from.y + d.dy * len)
        }
        let w = 0.062
        let far = color.opacity(0.45)

        // Floor and props
        var floor = Path(); floor.move(to: pt(CGPoint(x: 0.05, y: 0.9))); floor.addLine(to: pt(CGPoint(x: 0.95, y: 0.9)))
        ctx.stroke(floor, with: .color(color.opacity(0.18)), style: StrokeStyle(lineWidth: s * 0.012, lineCap: .round))
        switch motion.prop {
        case .wall:
            ctx.fill(Path(CGRect(x: ox + 0.06 * s, y: oy + 0.1 * s, width: 0.05 * s, height: 0.8 * s)), with: .color(color.opacity(0.12)))
        case .chair:
            var c = Path()
            c.addRoundedRect(in: CGRect(x: ox + 0.3 * s, y: oy + 0.585 * s, width: 0.2 * s, height: 0.03 * s), cornerSize: CGSize(width: 4, height: 4))
            c.addRect(CGRect(x: ox + 0.3 * s, y: oy + 0.36 * s, width: 0.025 * s, height: 0.54 * s))
            c.addRect(CGRect(x: ox + 0.475 * s, y: oy + 0.6 * s, width: 0.025 * s, height: 0.3 * s))
            ctx.fill(c, with: .color(color.opacity(0.15)))
        case .ball:
            ctx.fill(Path(ellipseIn: CGRect(x: ox + 0.62 * s, y: oy + 0.62 * s, width: 0.09 * s, height: 0.09 * s)), with: .color(Theme.peach.opacity(0.9)))
        case .none: break
        }

        let hip = p.hip
        let shoulder = step(hip, p.torso, 0.29)
        let headC = step(shoulder, p.torso + p.head, 0.11)

        func limb(_ from: CGPoint, _ a: (Double, Double), _ l1: Double, _ l2: Double, _ col: Color, _ width: Double) {
            let j = step(from, a.0, l1), e = step(j, a.1, l2)
            var path = Path(); path.move(to: pt(from)); path.addLine(to: pt(j)); path.addLine(to: pt(e))
            ctx.stroke(path, with: .color(col), style: StrokeStyle(lineWidth: s * width, lineCap: .round, lineJoin: .round))
        }
        // far limbs behind the body
        limb(hip, p.leg2, 0.21, 0.2, far, w)
        limb(shoulder, p.arm2, 0.14, 0.13, far, w * 0.8)
        // torso
        var torso = Path(); torso.move(to: pt(hip)); torso.addLine(to: pt(shoulder))
        ctx.stroke(torso, with: .color(color), style: StrokeStyle(lineWidth: s * w * 1.55, lineCap: .round))
        // head
        let r = 0.058 * s
        let hc = pt(headC)
        ctx.fill(Path(ellipseIn: CGRect(x: hc.x - r, y: hc.y - r, width: r * 2, height: r * 2)), with: .color(color))
        // ponytail: a small soft accent behind the head
        let back = step(headC, p.torso + p.head - 120, 0.06)
        let bp = pt(back)
        ctx.fill(Path(ellipseIn: CGRect(x: bp.x - r * 0.5, y: bp.y - r * 0.5, width: r, height: r)), with: .color(color.opacity(0.8)))
        // near limbs in front
        limb(hip, p.leg, 0.21, 0.2, color, w)
        limb(shoulder, p.arm, 0.14, 0.13, color, w * 0.8)
    }
}

/// Short form notes shown under each move.
extension Exercise {
    var safetyNote: String {
        if risksBack { return L("Keep your lower back heavy on the mat. Bend your knees if it pinches.") }
        if focus.contains(.flexibility) { return L("Breathe slowly. Stretch to a gentle 6 out of 10, never pain.") }
        if equipment == .wall { return L("Keep contact with the wall and move slowly.") }
        return L("Slow and controlled beats fast. Quality over reps.")
    }
}

#if DEBUG
/// Launch with -poseGrid to review every move's animation at once.
struct PoseGridView: View {
    var page = 0
    var body: some View {
        let list = Array(ExerciseLibrary.all.dropFirst(page * 24).prefix(24))
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
            ForEach(list) { ex in
                VStack(spacing: 0) {
                    ZStack {
                        PoseFigure(motion: MotionLibrary.motion(for: ex), color: .gray.opacity(0.5), fixedPhase: 0)
                        PoseFigure(motion: MotionLibrary.motion(for: ex), fixedPhase: 1)
                    }.frame(height: 88)
                    Text(ex.id).font(.system(size: 9))
                }
                .background(Theme.blush.opacity(0.4))
            }
        }
        .padding(6)
    }
}
#endif
