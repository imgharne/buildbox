import SwiftUI
import Charts
import PhotosUI

struct ProgressTabView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @State private var showPaywall = false
    @State private var showWeight = false
    @State private var showMeal = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    statsRow
                    calorieBalance
                    weightCard
                    BannerAdView()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Progress")
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showWeight) { AddWeightView() }
        .sheet(isPresented: $showMeal) { MealLogView() }
    }

    private func gated(_ a: () -> Void) { if purchases.isPremium { a() } else { showPaywall = true } }

    private var statsRow: some View {
        HStack(spacing: 12) {
            stat("\(store.sessions.count)", L("Sessions"), "checkmark.circle")
            stat("\(store.totalMinutes)", L("Minutes"), "clock")
            stat("\(store.streak)", L("Streak"), "flame")
        }
    }
    private func stat(_ v: String, _ t: String, _ i: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: i).foregroundStyle(Theme.rose)
            Text(v).font(.title2.bold())
            Text(t).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).card()
    }

    private var calorieBalance: some View {
        let eaten = store.caloriesEaten(), burned = store.caloriesBurned()
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Calorie balance").font(.headline)
                Spacer()
                Button { gated { showMeal = true } } label: {
                    HStack(spacing: 4) { Label("Meal photo", systemImage: "camera"); if !purchases.isPremium { PremiumBadge() } }
                        .font(.footnote.weight(.semibold))
                }
            }
            HStack {
                balanceItem("\(eaten)", L("eaten"), "fork.knife")
                Text("−").font(.title2)
                balanceItem("\(burned)", L("burned"), "flame.fill")
                Text("=").font(.title2)
                balanceItem("\(eaten - burned)", L("net kcal"), "equal.circle")
            }
        }
        .card()
    }
    private func balanceItem(_ v: String, _ t: String, _ i: String) -> some View {
        VStack { Image(systemName: i).foregroundStyle(Theme.rose); Text(v).font(.headline); Text(t).font(.caption2).foregroundStyle(.secondary) }
            .frame(maxWidth: .infinity)
    }

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Weight & waist").font(.headline)
                Spacer()
                Button { showWeight = true } label: { Image(systemName: "plus.circle.fill").font(.title2) }
            }
            if store.weights.isEmpty {
                Text("Log your weight to see your chart.").font(.footnote).foregroundStyle(.secondary)
            } else {
                Chart(store.weights.sorted { $0.date < $1.date }) { e in
                    LineMark(x: .value("Date", e.date), y: .value("kg", e.kg))
                        .foregroundStyle(Theme.rose).interpolationMethod(.catmullRom)
                    AreaMark(x: .value("Date", e.date), y: .value("kg", e.kg))
                        .foregroundStyle(LinearGradient(colors: [Theme.rose.opacity(0.25), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                    PointMark(x: .value("Date", e.date), y: .value("kg", e.kg)).foregroundStyle(Theme.deepRose)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 170)
                if let first = store.weights.min(by: { $0.date < $1.date }), let last = store.weights.max(by: { $0.date < $1.date }) {
                    HStack {
                        Text(String(format: L("%.1f kg lost"), max(0, first.kg - last.kg))).font(.subheadline.bold()).foregroundStyle(Theme.deepRose)
                        Spacer()
                        if let w1 = first.waistCm, let w2 = last.waistCm {
                            Text(String(format: L("Waist −%.1f cm"), max(0, w1 - w2))).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .card()
    }

}

struct AddWeightView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var ads: AdManager
    @Environment(\.dismiss) private var dismiss
    @State private var kg = 60.0
    @State private var waist = 72.0
    var body: some View {
        NavigationStack {
            Form {
                Stepper(String(format: L("Weight: %.1f kg"), kg), value: $kg, in: 30...200, step: 0.1)
                Stepper(String(format: L("Waist: %.1f cm"), waist), value: $waist, in: 40...160, step: 0.5)
            }
            .navigationTitle("Log weight")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.weights.append(WeightEntry(date: Date(), kg: kg, waistCm: waist)); dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { ads.trigger(.itemSaved) } }
                }
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .onAppear { if let l = store.weights.last { kg = l.kg; waist = l.waistCm ?? waist } }
        }
        .presentationDetents([.medium])
    }
}
