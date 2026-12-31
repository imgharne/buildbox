import SwiftUI

struct OnboardingFlow: View {
    @EnvironmentObject var store: UserStore
    @AppStorage("hasCompletedOnboarding") private var done = false
    @State private var step = 0
    @State private var answers = QuizAnswers()
    @State private var showPaywall = false

    private let quizSteps = 6

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 20) {
                if step > 0 && step <= quizSteps {
                    HStack {
                        Button { withAnimation { step -= 1 } } label: { Image(systemName: "chevron.left") }
                        ProgressView(value: Double(step), total: Double(quizSteps)).tint(Theme.rose)
                    }
                    .padding(.horizontal)
                }
                content
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
            .padding(.top)
        }
        .fullScreenCover(isPresented: $showPaywall, onDismiss: finish) {
            PaywallView(context: .onboarding)
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case 0: welcome
        case 1:
            QuizStep(title: "What's your main goal?") {
                ForEach(Goal.allCases) { g in
                    OptionRow(title: g.title, icon: g.icon, selected: answers.goal == g) { answers.goal = g; next() }
                }
            }
        case 2:
            QuizStep(title: "Which area do you want to tone?") {
                ForEach([Focus.belly, .legs, .glutes, .back, .arms, .flexibility, .fullBody]) { f in
                    OptionRow(title: f.title, icon: f.icon, selected: answers.focus == f) { answers.focus = f; next() }
                }
            }
        case 3:
            QuizStep(title: "Your pilates level") {
                ForEach(Level.allCases) { l in
                    OptionRow(title: l.title, icon: "chart.bar.fill", selected: answers.level == l) { answers.level = l; next() }
                }
            }
        case 4:
            QuizStep(title: "How much time per day?") {
                ForEach([5, 10, 15, 20, 30], id: \.self) { m in
                    OptionRow(title: String(format: L("%d min"), m), icon: "clock", selected: answers.minutes == m) { answers.minutes = m; next() }
                }
            }
        case 5:
            QuizStep(title: "Any injuries we should know about?") {
                ForEach(Injury.allCases) { i in
                    OptionRow(title: i.title, icon: i == .none ? "checkmark.seal" : "bandage",
                              selected: answers.injuries.contains(i)) { toggle(i) }
                }
                PrimaryButton(title: "Continue") { next() }.padding(.top, 8)
            }
        case 6:
            QuizStep(title: "What do you have at home?") {
                ForEach(Equipment.allCases) { e in
                    OptionRow(title: e.title, icon: e.icon, selected: answers.equipment.contains(e)) {
                        if answers.equipment.contains(e) { answers.equipment.remove(e) } else { answers.equipment.insert(e) }
                    }
                }
                TextField(L("Your name (optional)"), text: $answers.name)
                    .padding().background(.white).clipShape(RoundedRectangle(cornerRadius: 16))
                PrimaryButton(title: "Build my plan", icon: "sparkles") {
                    if answers.equipment.isEmpty { answers.equipment = [.mat] }
                    store.quiz = answers
                    next()
                }
            }
        case 7:
            BuildingPlanView { withAnimation { step = 8 } }
        default:
            PlanReadyView(answers: answers) {
                NotificationManager.requestAndSchedule()
                showPaywall = true
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle().fill(Theme.blush).frame(width: 220, height: 220)
                Circle().fill(Theme.lavender.opacity(0.6)).frame(width: 150, height: 150).offset(x: 70, y: -60)
                Image(systemName: "figure.pilates").font(.system(size: 110)).foregroundStyle(Theme.deepRose)
            }
            Text("Pilates Girl").font(.system(size: 40, weight: .bold, design: .serif)).foregroundStyle(Theme.ink)
            Text("Belly, wall & mat pilates at home.\nYour soft, personal plan in 60 seconds.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Spacer()
            PrimaryButton(title: "Take the 60-second quiz") { next() }.padding(.horizontal, 24)
            Text("3-day free trial · no equipment needed").font(.footnote).foregroundStyle(.secondary).padding(.bottom)
        }
    }

    private func toggle(_ i: Injury) {
        if i == .none { answers.injuries = [.none]; return }
        answers.injuries.remove(.none)
        if answers.injuries.contains(i) { answers.injuries.remove(i) } else { answers.injuries.insert(i) }
        if answers.injuries.isEmpty { answers.injuries = [.none] }
    }

    private func next() { withAnimation(.spring(duration: 0.35)) { step += 1 } }
    private func finish() { done = true }
}

private struct QuizStep<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.system(.title, design: .serif).weight(.bold)).foregroundStyle(Theme.ink).padding(.bottom, 8)
                content
            }
            .padding(24)
        }
    }
}

struct OptionRow: View {
    let title: String
    let icon: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title3).frame(width: 36, height: 36)
                    .background(selected ? Color.white.opacity(0.3) : Theme.blush.opacity(0.6)).clipShape(Circle())
                Text(title).font(.headline)
                Spacer()
                if selected { Image(systemName: "checkmark.circle.fill") }
            }
            .padding(14)
            .foregroundStyle(selected ? .white : Theme.ink)
            .background(selected ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct BuildingPlanView: View {
    let done: () -> Void
    @State private var progress = 0.0
    @State private var line = 0
    private let lines = ["Analyzing your goal…", "Choosing gentle moves for your body…", "Balancing core, legs & posture…", "Your plan is almost ready…"]
    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle().stroke(Theme.blush, lineWidth: 14)
                Circle().trim(from: 0, to: progress).stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(progress * 100))%").font(.largeTitle.bold()).foregroundStyle(Theme.ink)
            }
            .frame(width: 180, height: 180)
            Text(LocalizedStringKey(lines[line])).font(.headline).foregroundStyle(Theme.ink)
            Spacer()
        }
        .task {
            for i in 1...40 {
                try? await Task.sleep(nanoseconds: 70_000_000)
                progress = Double(i) / 40
                line = min(lines.count - 1, i / 10)
            }
            done()
        }
    }
}

private struct PlanReadyView: View {
    let answers: QuizAnswers
    let next: () -> Void
    var body: some View {
        let program = PlanEngine.recommendedProgram(for: answers)
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 60)).foregroundStyle(Theme.rose)
                Text(answers.name.isEmpty ? L("Your plan is ready!") : String(format: L("%@, your plan is ready!"), answers.name))
                    .font(.system(.title, design: .serif).bold()).multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 14) {
                    planLine("target", L("Goal"), answers.goal.title)
                    planLine("star", L("Program"), L(program.title))
                    planLine("clock", L("Daily"), String(format: L("%d min · Today's Pilates"), answers.minutes))
                    planLine("chart.bar", L("Level"), answers.level.title)
                    planLine("heart", L("Safe for"), answers.injuries.map(\.title).joined(separator: ", "))
                }
                .card()
                Text("Your plan adapts every day: tap \"too easy\" and tomorrow gets harder; say \"my back hurts\" and risky moves are swapped out.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                PrimaryButton(title: "Start my plan") { next() }
            }
            .padding(24)
        }
    }
    private func planLine(_ icon: String, _ k: String, _ v: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(Theme.rose).frame(width: 26)
            Text(k).foregroundStyle(.secondary)
            Spacer()
            Text(v).fontWeight(.semibold).multilineTextAlignment(.trailing)
        }
    }
}
