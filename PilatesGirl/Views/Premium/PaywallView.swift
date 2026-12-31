import SwiftUI
import RevenueCat

struct PaywallView: View {
    /// .onboarding and .hard are the hard paywall: no close button, the app opens only with an active subscription.
    enum Context { case onboarding, feature, hard }
    private var closable: Bool { context == .feature }
    var context: Context = .feature

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var ads: AdManager
    @State private var selected: Package?

    private let features: [(String, String)] = [
        ("figure.pilates", "Animated coach shows every move"),
        ("calendar", "All programs, incl. 30-day splits"),
        ("fork.knife", "Meal photos & calorie balance"),
        ("person.3", "Lose Weight Together challenges"),
        ("sparkles", "A new guided session every day"),
    ]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(Theme.blush).frame(width: 130, height: 130)
                        Image(systemName: "crown.fill").font(.system(size: 54)).foregroundStyle(Theme.accentGradient)
                    }
                    .padding(.top, 30)
                    Text("Pilates Girl Premium").font(.system(.largeTitle, design: .serif).bold()).multilineTextAlignment(.center)
                    Text("Your plan is ready. Unlock everything and reach your goal faster.")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(features, id: \.1) { f in
                            HStack(spacing: 12) {
                                Image(systemName: f.0).foregroundStyle(Theme.rose).frame(width: 26)
                                Text(LocalizedStringKey(f.1))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()

                    if purchases.packages.isEmpty {
                        VStack(spacing: 8) {
                            if purchases.isLoading { ProgressView() }
                            Text(PurchaseManager.hasValidKey ? "Loading plans…" : "Plans unavailable – RevenueCat key not set.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }.padding()
                    } else {
                        ForEach(purchases.packages, id: \.identifier) { pkg in
                            PackageRow(package: pkg, isSelected: selected?.identifier == pkg.identifier) { selected = pkg }
                        }
                    }

                    PrimaryButton(title: selectedCTA) {
                        guard let p = selected ?? purchases.packages.first else { return }
                        Task { if await purchases.purchase(p) { dismiss() } }
                    }
                    .disabled(purchases.packages.isEmpty || purchases.isLoading)
                    .opacity(purchases.packages.isEmpty ? 0.5 : 1)

                    Text("Cancel anytime in Settings. Subscription renews automatically unless cancelled at least 24 hours before the end of the period.")
                        .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    HStack(spacing: 18) {
                        Button("Restore") { Task { await purchases.restore(); if purchases.isPremium { dismiss() } } }
                        Link("Terms", destination: AppConfig.termsURL)
                        Link("Privacy", destination: AppConfig.privacyURL)
                    }
                    .font(.footnote)
                    #if DEBUG
                    Button("Debug: toggle premium") { purchases.debugTogglePremium(); dismiss() }.font(.caption)
                    #endif
                }
                .padding(24)
            }
            if closable { Button {
                dismiss()
                if context == .feature && !purchases.isPremium {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { ads.trigger(.paywallClosed) }
                }
            } label: {
                Image(systemName: "xmark").font(.headline).padding(10).background(.white.opacity(0.8)).clipShape(Circle())
            }
            .padding() }
        }
        .task {
            if purchases.packages.isEmpty { await purchases.loadOfferings() }
            selected = selected ?? purchases.packages.first
        }
        .interactiveDismissDisabled(!closable)
        .alert(L("Notice"), isPresented: Binding(get: { purchases.errorMessage != nil }, set: { if !$0 { purchases.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(purchases.errorMessage ?? "") }
    }

    private var selectedCTA: LocalizedStringKey {
        let p = selected ?? purchases.packages.first
        return p?.trialText != nil ? "Start my free trial" : "Continue"
    }
}

private struct PackageRow: View {
    let package: Package
    let isSelected: Bool
    let tap: () -> Void
    var body: some View {
        Button(action: tap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(package.periodLabel).font(.headline)
                        if package.packageType == .annual {
                            Text("BEST VALUE").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.rose).foregroundStyle(.white).clipShape(Capsule())
                        }
                    }
                    if let t = package.trialText { Text(t).font(.caption).foregroundStyle(Theme.deepRose) }
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(package.localizedPriceString).font(.headline)
                    if package.packageType == .annual, let m = package.storeProduct.localizedPricePerMonth {
                        Text(String(format: L("%@ / month"), m)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(isSelected ? Theme.rose : .clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
    }
}
