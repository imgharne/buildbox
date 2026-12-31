import SwiftUI

struct ProgramsView: View {
    @EnvironmentObject var store: UserStore
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    section("Flat Belly", [ProgramCatalog.bellyReset])
                    VStack(alignment: .leading, spacing: 6) {
                        section("Asian Pilates", [ProgramCatalog.slimLegs, ProgramCatalog.straightBack, ProgramCatalog.smallWaist, ProgramCatalog.morningGlow])
                        Text("Slow, low-impact toning for a long & lean look — 10–15 min with soft music.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    section("Splits Journey", [ProgramCatalog.frontSplits, ProgramCatalog.middleSplits])
                    BannerAdView()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Programs")
            .navigationDestination(for: String.self) { id in
                if let p = ProgramCatalog.byId(id) { ProgramDetailView(program: p) }
            }
        }
    }

    private func section(_ title: LocalizedStringKey, _ programs: [Program]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(.title2, design: .serif).bold()).foregroundStyle(Theme.ink)
            ForEach(programs) { p in
                NavigationLink(value: p.id) { ProgramCard(program: p, done: store.programs[p.id]?.completedDays.count ?? 0) }
                    .buttonStyle(.plain)
            }
        }
    }
}

struct ProgramCard: View {
    let program: Program
    let done: Int
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: program.icon).font(.system(size: 34)).foregroundStyle(.white)
                .frame(width: 74, height: 74)
                .background(LinearGradient(colors: program.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            VStack(alignment: .leading, spacing: 4) {
                Text(L(program.title)).font(.headline).foregroundStyle(Theme.ink)
                Text(L(program.tagline)).font(.footnote).foregroundStyle(.secondary)
                ProgressView(value: Double(done), total: Double(program.days)).tint(Theme.rose)
                Text(String(format: L("%d of %d days"), done, program.days)).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

struct ProgramDetailView: View {
    let program: Program
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @State private var playing: PlayRequest?
    @State private var showPaywall = false
    @State private var showLimit = false
    @State private var locked: PlayRequest?

    var body: some View {
        let done = store.programs[program.id]?.completedDays ?? []
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: program.icon).font(.system(size: 44)).foregroundStyle(.white)
                    Text(L(program.title)).font(.system(.largeTitle, design: .serif).bold()).foregroundStyle(.white)
                    Text(L(program.tagline)).foregroundStyle(.white.opacity(0.9))
                    Text(String(format: L("%d of %d days"), done.count, program.days)).font(.footnote.bold()).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .background(LinearGradient(colors: program.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 26))

                if program.style == .splits { splitsGoal }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                    ForEach(0..<program.days, id: \.self) { d in
                        let w = program.workout(day: d)
                        Button { start(w, day: d) } label: {
                            ZStack {
                                Circle().fill(done.contains(d) ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white))
                                if w.isPremium && !purchases.isPremium {
                                    Image(systemName: "lock.fill").font(.caption).foregroundStyle(.secondary)
                                } else {
                                    Text("\(d + 1)").font(.headline).foregroundStyle(done.contains(d) ? .white : Theme.ink)
                                }
                            }
                            .frame(height: 54)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .card(Theme.cream)

                if !purchases.isPremium {
                    Text("First week free. Unlock all days with Premium.").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $playing) { WorkoutPlayerView(request: $0) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showLimit) { DailyLimitSheet(onPremium: { showLimit = false; showPaywall = true }) }
        .unlockable($locked, playing: $playing, showPaywall: $showPaywall)
    }

    private var splitsGoal: some View {
        let goal = store.programs[program.id]?.goalDate ?? Calendar.current.date(byAdding: .day, value: 30, to: Date())!
        let daysLeft = max(0, Calendar.current.dateComponents([.day], from: Date(), to: goal).day ?? 0)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading) {
                    Text(String(format: L("%d days to your split"), daysLeft)).font(.title3.bold())
                    DatePicker("Goal date", selection: Binding(get: { goal }, set: { d in
                        var p = store.programs[program.id] ?? ProgramProgress(programId: program.id)
                        p.goalDate = d; store.programs[program.id] = p
                    }), in: Date()..., displayedComponents: .date).font(.footnote)
                }
            }
        }
        .card()
    }

    private func start(_ w: Workout, day: Int) {
        if w.isPremium && !purchases.isPremium { locked = PlayRequest(workout: w, programId: program.id, day: day); return }
        guard store.canStartWorkout(isPremium: purchases.isPremium) else { showLimit = true; return }
        playing = PlayRequest(workout: w, programId: program.id, day: day)
    }
}
