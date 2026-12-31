import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @State private var equipment: Equipment?
    @State private var length: Int?
    @State private var level: Level?
    @State private var playing: PlayRequest?
    @State private var showPaywall = false
    @State private var showLimit = false
    @State private var locked: PlayRequest?

    private var filtered: [Workout] {
        ProgramCatalog.library.filter { w in
            (equipment == nil || w.equipment.contains(equipment!)) &&
            (level == nil || w.level == level!) &&
            (length == nil || abs(w.minutes - length!) <= (length! <= 10 ? 3 : 6))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    filters
                    ForEach(filtered) { w in
                        Button { start(w) } label: { WorkoutRow(workout: w, locked: w.isPremium && !purchases.isPremium) }
                            .buttonStyle(.plain)
                    }
                    if filtered.isEmpty {
                        Text("No sessions match these filters yet.").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding()
                    }
                    BannerAdView()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Mat, Wall & Home")
        }
        .fullScreenCover(item: $playing) { WorkoutPlayerView(request: $0) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showLimit) { DailyLimitSheet(onPremium: { showLimit = false; showPaywall = true }) }
        .unlockable($locked, playing: $playing, showPaywall: $showPaywall)
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    chip(L("All"), equipment == nil) { equipment = nil }
                    ForEach(Equipment.allCases) { e in chip(e.title, equipment == e) { equipment = equipment == e ? nil : e } }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach([5, 10, 20, 30], id: \.self) { m in chip(String(format: L("%d min"), m), length == m) { length = length == m ? nil : m } }
                    ForEach(Level.allCases) { l in chip(l.title, level == l) { level = level == l ? nil : l } }
                }
            }
        }
    }

    private func chip(_ t: String, _ sel: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { TagChip(text: t, selected: sel) }.buttonStyle(.plain)
    }

    private func start(_ w: Workout) {
        if w.isPremium && !purchases.isPremium { locked = PlayRequest(workout: w); return }
        guard store.canStartWorkout(isPremium: purchases.isPremium) else { showLimit = true; return }
        playing = PlayRequest(workout: w)
    }
}

struct WorkoutRow: View {
    let workout: Workout
    var locked = false
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: workout.exercises.first?.icon ?? "figure.pilates")
                .font(.title2).foregroundStyle(Theme.deepRose)
                .frame(width: 56, height: 56).background(Theme.blush).clipShape(RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 3) {
                Text(L(workout.title)).font(.headline).foregroundStyle(Theme.ink)
                Text(L(workout.subtitle)).font(.footnote).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(String(format: L("%d min"), workout.minutes))
                    Text("·"); Text(workout.level.title)
                    ForEach(Array(workout.equipment).sorted { $0.rawValue < $1.rawValue }) { Image(systemName: $0.icon) }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: locked ? "lock.fill" : "play.circle.fill").font(.title2)
                .foregroundStyle(locked ? Color.secondary : Theme.rose)
        }
        .card()
    }
}
