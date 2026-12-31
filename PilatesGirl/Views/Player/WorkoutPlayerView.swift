import SwiftUI
import Combine

struct WorkoutPlayerView: View {
    let request: PlayRequest
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var remaining = 0
    @State private var resting = false
    @State private var paused = false
    @State private var finished = false
    @State private var started = false
    @State private var voiceOn = true
    @State private var preparing = true
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var moves: [Exercise] { request.workout.exercises }
    private var current: Exercise? { moves.indices.contains(index) ? moves[index] : nil }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if finished {
                WorkoutSummaryView(workout: request.workout) { feedback in
                    store.complete(request.workout, programId: request.programId, day: request.day, feedback: feedback)
                    dismiss()
                }
            } else if let ex = current {
                player(ex)
            }
        }
        .onAppear {
            guard !started else { return }
            started = true
            remaining = 5   // "Get ready": watch the coach before the timer starts
            UIApplication.shared.isIdleTimerDisabled = true
            if let f = moves.first { speak(String(format: L("Let's begin. %@. %@"), f.localizedName, L("Watch the coach, then follow along."))) }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onReceive(timer) { _ in tick() }
    }

    private func player(_ ex: Exercise) -> some View {
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline) }
                Spacer()
                Text(String(format: L("%d / %d"), index + 1, moves.count)).font(.subheadline.bold())
                Spacer()
                Button { voiceOn.toggle() } label: { Image(systemName: voiceOn ? "speaker.wave.2.fill" : "speaker.slash") }
            }
            .foregroundStyle(Theme.ink)
            ProgressView(value: Double(index), total: Double(max(1, moves.count))).tint(Theme.rose)

            Spacer()
            ZStack {
                Circle().fill(resting ? Theme.mint : Theme.blush).frame(width: 260, height: 260)
                Circle().trim(from: 0, to: progressFraction(ex))
                    .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90)).frame(width: 280, height: 280)
                    .animation(.linear(duration: 1), value: remaining)
                PoseFigure(motion: MotionLibrary.motion(for: shownMove(ex)), paused: paused,
                           color: resting ? Theme.deepRose.opacity(0.75) : Theme.deepRose)
                    .frame(width: 220, height: 220).clipShape(Circle())
            }
            .overlay(alignment: .topLeading) {
                if resting || preparing {
                    Text(preparing ? L("Get ready") : L("Up next"))
                        .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Theme.ink).foregroundStyle(.white).clipShape(Capsule())
                }
            }
            Text("\(remaining)").font(.system(size: 46, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
            VStack(spacing: 8) {
                Text(resting ? String(format: L("Next: %@"), nextName) : ex.localizedName).font(.system(.title, design: .serif).bold())
                    .multilineTextAlignment(.center)
                Text(resting ? L("Rest & breathe") : ex.localizedCue)
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal)
                if !resting {
                    Label(ex.safetyNote, systemImage: "heart.text.square")
                        .font(.footnote).foregroundStyle(Theme.deepRose)
                        .padding(10).background(Theme.blush.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            Spacer()
            HStack(spacing: 36) {
                Button { go(to: index - 1) } label: { Image(systemName: "backward.fill") }.disabled(index == 0)
                Button { paused.toggle() } label: {
                    Image(systemName: paused ? "play.fill" : "pause.fill").font(.title)
                        .frame(width: 76, height: 76).background(Theme.accentGradient).foregroundStyle(.white).clipShape(Circle())
                }
                Button { advance() } label: { Image(systemName: "forward.fill") }
            }
            .font(.title2).foregroundStyle(Theme.ink)
        }
        .padding(24)
    }

    /// During rest the coach already demonstrates the next move.
    private func shownMove(_ ex: Exercise) -> Exercise { resting && moves.indices.contains(index + 1) ? moves[index + 1] : ex }

    private var nextName: String { moves.indices.contains(index + 1) ? moves[index + 1].localizedName : L("Finish") }

    private func progressFraction(_ ex: Exercise) -> CGFloat {
        let total = preparing ? 5 : resting ? request.workout.restSeconds : ex.seconds
        return CGFloat(total - remaining) / CGFloat(max(1, total))
    }

    private func tick() {
        guard started, !paused, !finished else { return }
        if remaining > 1 {
            remaining -= 1
            if remaining == 3 && !resting { speak("3") }
        } else {
            advance()
        }
    }

    private func advance() {
        if preparing {
            preparing = false
            remaining = moves[index].seconds
            speak(moves[index].localizedCue)
            return
        }
        if !resting && index < moves.count - 1 && request.workout.restSeconds > 0 {
            resting = true
            remaining = request.workout.restSeconds
            speak(String(format: L("Rest. Next up, %@"), nextName))
        } else {
            go(to: index + 1)
        }
    }

    private func go(to i: Int) {
        resting = false
        preparing = false
        guard i >= 0 else { return }
        if i >= moves.count { finished = true; speak(L("Beautiful work. You're done!")); return }
        index = i
        remaining = moves[i].seconds
        speak("\(moves[i].localizedName). \(moves[i].localizedCue)")
    }

    private func speak(_ s: String) { if voiceOn { VoiceGuide.shared.say(s) } }
}

struct WorkoutSummaryView: View {
    let workout: Workout
    let done: (DayFeedback?) -> Void
    @State private var feedback: DayFeedback?
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            StreakFlower(streak: UserStore.shared.streak + 1, size: 140)
            Text("Session complete 🌸").font(.system(.largeTitle, design: .serif).bold())
            Text(String(format: L("%d min · ~%d kcal"), workout.minutes, Int(Double(workout.totalSeconds) / 60 * 5.5)))
                .foregroundStyle(.secondary)
            Text("How did it feel? Your plan adapts.").font(.headline).padding(.top)
            VStack(spacing: 10) {
                fb(.tooEasy, "😎", "Too easy")
                fb(.justRight, "🥰", "Just right")
                fb(.tooHard, "🥵", "Too hard")
                fb(.backHurts, "🤕", "My back hurts")
            }
            Spacer()
            PrimaryButton(title: "Done") { done(feedback) }
        }
        .padding(24)
    }
    private func fb(_ f: DayFeedback, _ emoji: String, _ title: LocalizedStringKey) -> some View {
        Button { feedback = f } label: {
            HStack { Text(emoji); Text(title); Spacer(); if feedback == f { Image(systemName: "checkmark") } }
                .padding(14).background(feedback == f ? Theme.blush : .white).clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}
