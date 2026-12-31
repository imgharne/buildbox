import SwiftUI

/// A flower that "blooms" as the streak grows.
struct StreakFlower: View {
    let streak: Int
    var size: CGFloat = 70
    var body: some View {
        let petals = min(8, max(1, streak))
        let bloom = min(1.0, Double(streak) / 14.0)
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Ellipse()
                    .fill(i < petals ? Theme.rose.opacity(0.45 + bloom * 0.5) : Theme.blush.opacity(0.5))
                    .frame(width: size * 0.32, height: size * (0.38 + bloom * 0.12))
                    .offset(y: -size * 0.26)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
            Circle().fill(Theme.peach).frame(width: size * 0.3)
            Text("\(streak)").font(.system(size: size * 0.16, weight: .bold)).foregroundStyle(Theme.deepRose)
        }
        .frame(width: size, height: size)
    }
}

struct StreakFlowerCard: View {
    let streak: Int
    var body: some View {
        HStack(spacing: 16) {
            StreakFlower(streak: streak)
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: L("%d-day streak"), streak)).font(.headline)
                Text(streak == 0 ? L("Plant your first flower today 🌱") : L("Your flower is blooming — keep it soft & steady"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .card()
    }
}

struct HabitChecklist: View {
    @EnvironmentObject var store: UserStore
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Belly Reset habits").font(.headline)
            HStack {
                Image(systemName: "drop.fill").foregroundStyle(.cyan)
                Text(String(format: L("Water %d/%d"), store.today.water, store.waterGoal))
                Spacer()
                Button { if store.today.water > 0 { store.today.water -= 1 } } label: { Image(systemName: "minus.circle") }
                Button { store.today.water += 1 } label: { Image(systemName: "plus.circle.fill") }
            }
            ProgressView(value: Double(min(store.today.water, store.waterGoal)), total: Double(store.waterGoal)).tint(.cyan)
            Toggle(isOn: $store.today.steps) { Label("8,000 steps", systemImage: "figure.walk") }
            Toggle(isOn: $store.today.sleep) { Label("7+ hours sleep", systemImage: "bed.double.fill") }
        }
        .tint(Theme.rose)
        .card()
    }
}

struct BloatCheckCard: View {
    @EnvironmentObject var store: UserStore
    let start: (Workout) -> Void
    private let faces = ["😌", "🙂", "😐", "😣", "🎈"]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How bloated do you feel today?").font(.headline)
            HStack {
                ForEach(1...5, id: \.self) { lvl in
                    Button { store.today.bloat = lvl } label: {
                        Text(faces[lvl - 1]).font(.title)
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                            .background(store.today.bloat == lvl ? Theme.blush : .clear)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let lvl = store.today.bloat {
                let s = PlanEngine.bloatSuggestion(level: lvl)
                Text(s.text).font(.footnote).foregroundStyle(.secondary)
                Button { start(s.workout) } label: {
                    Label(String(format: L("%@ · %d min"), s.workout.title, s.workout.minutes), systemImage: "play.circle.fill")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .card()
    }
}

struct FlowBuilderView: View {
    @EnvironmentObject var store: UserStore
    @Environment(\.dismiss) private var dismiss
    let start: (Workout) -> Void
    @State private var minutes = 15
    @State private var focus: Focus = .belly
    @State private var equipment: Set<Equipment> = [.mat]
    @State private var music = "Soft piano"
    private let musicOptions = ["Soft piano", "Lo-fi", "K-pop chill", "Nature", "No music"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Time") {
                    Picker("Minutes", selection: $minutes) {
                        ForEach([5, 10, 15, 20, 30], id: \.self) { Text(String(format: L("%d min"), $0)).tag($0) }
                    }.pickerStyle(.segmented)
                }
                Section("Focus") {
                    Picker("Focus", selection: $focus) { ForEach(Focus.allCases) { Text($0.title).tag($0) } }
                }
                Section("Equipment") {
                    ForEach(Equipment.allCases) { e in
                        Toggle(e.title, isOn: Binding(get: { equipment.contains(e) },
                                                       set: { if $0 { equipment.insert(e) } else { equipment.remove(e) } }))
                    }
                }
                Section("Music") {
                    Picker("Music", selection: $music) { ForEach(musicOptions, id: \.self) { Text(LocalizedStringKey($0)).tag($0) } }
                }
                Section {
                    PrimaryButton(title: "Create my flow", icon: "wand.and.stars") {
                        let w = PlanEngine.buildFlow(.init(minutes: minutes, focus: focus,
                                                           equipment: equipment.isEmpty ? [.mat] : equipment, music: L(music)), store: store)
                        start(w)
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Flow Builder")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
