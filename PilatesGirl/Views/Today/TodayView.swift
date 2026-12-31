import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var ads: AdManager
    @State private var playing: PlayRequest?
    @State private var showPaywall = false
    @State private var showLimit = false
    @State private var showFlowBuilder = false
    @State private var locked: PlayRequest?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    todaysPilates
                    StreakFlowerCard(streak: store.streak)
                    HabitChecklist()
                    BloatCheckCard { w in start(w) }
                    flowBuilderCard
                    BannerAdView()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .fullScreenCover(item: $playing) { req in WorkoutPlayerView(request: req) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showFlowBuilder) { FlowBuilderView { w in showFlowBuilder = false; start(w) } }
        .sheet(isPresented: $showLimit) { DailyLimitSheet(onPremium: { showLimit = false; showPaywall = true }) }
        .unlockable($locked, playing: $playing, showPaywall: $showPaywall)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month()))
                    .font(.subheadline).foregroundStyle(.secondary)
                Text(store.quiz.name.isEmpty ? L("Hi, pilates girl 🎀") : String(format: L("Hi, %@ 🎀"), store.quiz.name))
                    .font(.system(.title, design: .serif).bold()).foregroundStyle(Theme.ink)
            }
            Spacer()
            if !purchases.isPremium {
                Button { showPaywall = true } label: { PremiumBadge() }
            }
        }
    }

    private var todaysPilates: some View {
        let w = PlanEngine.todaysSession(store: store)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Today's Pilates", systemImage: "sparkles").font(.headline).foregroundStyle(.white)
                Spacer()
                if !purchases.isPremium { PremiumBadge() }
            }
            Text(String(format: L("%d min · %@ · %d moves"), w.minutes, store.quiz.focus.title, w.exercises.count))
                .foregroundStyle(.white.opacity(0.9))
            Text("Fresh every day, tuned to your feedback").font(.footnote).foregroundStyle(.white.opacity(0.85))
            Button {
                if purchases.isPremium { start(w) } else { locked = PlayRequest(workout: w) }
            } label: {
                Label("Start", systemImage: "play.fill").fontWeight(.semibold)
                    .padding(.horizontal, 22).padding(.vertical, 11)
                    .background(.white).foregroundStyle(Theme.deepRose).clipShape(Capsule())
            }
            // Free daily workout: next day of the recommended program
            let program = PlanEngine.recommendedProgram(for: store.quiz)
            let day = nextDay(program)
            Button { start(program.workout(day: day), programId: program.id, day: day) } label: {
                HStack {
                    Image(systemName: "gift")
                    Text(String(format: L("Free today: %@"), program.workout(day: day).title)).lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(.white)
                .padding(10).background(.white.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(20)
        .background(Theme.accentGradient)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.rose.opacity(0.35), radius: 14, y: 8)
    }

    private var flowBuilderCard: some View {
        Button { if purchases.isPremium { showFlowBuilder = true } else { showPaywall = true } } label: {
            HStack(spacing: 14) {
                Image(systemName: "wand.and.stars").font(.title2).foregroundStyle(Theme.rose)
                    .frame(width: 48, height: 48).background(Theme.blush).clipShape(Circle())
                VStack(alignment: .leading) {
                    HStack { Text("Flow Builder").font(.headline); if !purchases.isPremium { PremiumBadge() } }
                    Text("Pick music, time & focus — AI chains the moves").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private func nextDay(_ p: Program) -> Int {
        let done = store.programs[p.id]?.completedDays ?? []
        return (0..<p.days).first { !done.contains($0) } ?? 0
    }

    private func start(_ w: Workout, programId: String? = nil, day: Int? = nil) {
        if w.isPremium && !purchases.isPremium { locked = PlayRequest(workout: w, programId: programId, day: day); return }
        guard store.canStartWorkout(isPremium: purchases.isPremium) else { showLimit = true; return }
        playing = PlayRequest(workout: w, programId: programId, day: day)
    }
}

struct PlayRequest: Identifiable {
    let id = UUID()
    let workout: Workout
    var programId: String? = nil
    var day: Int? = nil
}

/// Free tier daily limit: watch an ad for one more session, or go premium.
struct DailyLimitSheet: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var ads: AdManager
    @Environment(\.dismiss) private var dismiss
    let onPremium: () -> Void
    @State private var failed = false
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "moon.stars.fill").font(.system(size: 50)).foregroundStyle(Theme.rose).padding(.top, 30)
            Text("You did today's free workout 🌸").font(.title2.bold()).multilineTextAlignment(.center)
            Text("Rest is part of the glow. Want one more session?").foregroundStyle(.secondary).multilineTextAlignment(.center)
            PrimaryButton(title: "Go unlimited with Premium", icon: "crown.fill", action: onPremium)
            Button {
                ads.showRewarded { earned in
                    if earned { store.unlockExtraSession(); dismiss() } else { failed = true }
                }
            } label: {
                Label("Watch a short ad for 1 extra session", systemImage: "play.rectangle")
                    .font(.subheadline.weight(.semibold))
            }
            .disabled(!ads.isRewardedReady)
            if failed { Text("Ad not available right now, try again in a moment.").font(.caption).foregroundStyle(.secondary) }
            Spacer()
        }
        .padding(24)
        .presentationDetents([.medium])
    }
}

/// Premium content for free users: start a trial, or watch a rewarded ad to unlock it once.
struct UnlockSheet: View {
    @EnvironmentObject var ads: AdManager
    @Environment(\.dismiss) private var dismiss
    let onPremium: () -> Void
    let onUnlocked: () -> Void
    @State private var failed = false
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "crown.fill").font(.system(size: 46)).foregroundStyle(Theme.accentGradient).padding(.top, 28)
            Text("This is a Premium session").font(.title2.bold()).multilineTextAlignment(.center)
            Text("Unlock all programs, the daily AI session and no ads.").foregroundStyle(.secondary).multilineTextAlignment(.center)
            PrimaryButton(title: "Start my free trial", icon: "sparkles", action: onPremium)
            Button {
                ads.showRewarded { earned in if earned { onUnlocked() } else { failed = true } }
            } label: {
                Label("Watch a short ad to unlock it once", systemImage: "play.rectangle.fill")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.blush.opacity(0.6)).clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!ads.isRewardedReady)
            if failed { Text("Ad not available right now, try again in a moment.").font(.caption).foregroundStyle(.secondary) }
            Spacer()
        }
        .padding(24)
        .presentationDetents([.medium])
    }
}

extension View {
    /// Shows UnlockSheet for a locked PlayRequest; unlocking by ad starts it.
    func unlockable(_ locked: Binding<PlayRequest?>, playing: Binding<PlayRequest?>, showPaywall: Binding<Bool>) -> some View {
        sheet(item: locked) { req in
            UnlockSheet(onPremium: {
                locked.wrappedValue = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showPaywall.wrappedValue = true }
            }, onUnlocked: {
                locked.wrappedValue = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { playing.wrappedValue = req }
            })
        }
    }
}
