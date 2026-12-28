import SwiftUI
import RevenueCat

/// Hard paywall. `.hard` and `.onboarding` have no close button; only `.feature` can be dismissed.
struct PaywallView: View {
    enum Context { case onboarding, feature, hard }
    var context: Context = .feature

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var purchases: PurchaseManager
    @State private var selected: Package?
    private var closable: Bool { context == .feature }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    PaywallHero().padding(.top, 24)
                    Text(LocalizedStringKey(AppConfig.paywallTitle))
                        .font(Theme.display(32)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    Text(LocalizedStringKey(AppConfig.paywallSubtitle))
                        .font(.callout).foregroundStyle(Theme.ink.opacity(0.7)).multilineTextAlignment(.center)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(AppConfig.premiumFeatures, id: \.1) { f in
                            HStack(spacing: 12) {
                                Image(systemName: f.0).font(.body.weight(.semibold)).foregroundStyle(Theme.primary).frame(width: 26)
                                Text(LocalizedStringKey(f.1)).foregroundStyle(Theme.ink)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).themedCard()

                    if let note = AppConfig.paywallNote() {
                        Label(LocalizedStringKey(note), systemImage: "info.circle")
                            .font(.footnote).foregroundStyle(Theme.ink.opacity(0.75)).frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if purchases.packages.isEmpty {
                        VStack(spacing: 8) {
                            if purchases.isLoading { ProgressView() }
                            Text(PurchaseManager.hasValidKey ? "Loading plans…" : "Plans unavailable – RevenueCat key not set.")
                                .font(.footnote).foregroundStyle(Theme.ink.opacity(0.6))
                            Button("Try again") { Task { await purchases.loadOfferings(userInitiated: true) } }.font(.footnote)
                        }.padding()
                    } else {
                        ForEach(purchases.packages, id: \.identifier) { pkg in
                            PlanRow(package: pkg, isSelected: (selected ?? purchases.packages.first)?.identifier == pkg.identifier) { selected = pkg }
                        }
                    }

                    ThemedButton(title: selectedCTA) {
                        guard let p = selected ?? purchases.packages.first else { return }
                        Task { if await purchases.purchase(p), closable || context == .onboarding { dismiss() } }
                    }
                    .disabled(purchases.packages.isEmpty || purchases.isLoading)
                    .opacity(purchases.packages.isEmpty ? 0.5 : 1)
                    if let p = selected ?? purchases.packages.first {
                        Text(billingLine(p)).font(.footnote).foregroundStyle(Theme.ink.opacity(0.6)).multilineTextAlignment(.center)
                    }

                    Text("Cancel anytime in Settings. Subscription renews automatically unless cancelled at least 24 hours before the end of the period.")
                        .font(.caption2).foregroundStyle(Theme.ink.opacity(0.55)).multilineTextAlignment(.center)
                    HStack(spacing: 18) {
                        Button("Restore") { Task { await purchases.restore(); if purchases.isPremium, context != .hard { dismiss() } } }
                        Link("Terms", destination: AppConfig.termsURL)
                        Link("Privacy", destination: AppConfig.privacyURL)
                    }
                    .font(.footnote).tint(Theme.primary)
                    #if DEBUG
                    Button("Debug: toggle premium") { purchases.debugTogglePremium() }.font(.caption)
                    #endif
                }
                .padding(24)
            }
            if closable {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).foregroundStyle(Theme.ink).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                }.padding()
            }
        }
        .interactiveDismissDisabled(!closable)
        .task {
            if purchases.packages.isEmpty { await purchases.loadOfferings() }
            selected = selected ?? purchases.packages.first
        }
        .alert(L("Notice"), isPresented: Binding(get: { purchases.errorMessage != nil }, set: { if !$0 { purchases.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(purchases.errorMessage ?? "") }
    }

    private var selectedCTA: LocalizedStringKey {
        guard let p = selected ?? purchases.packages.first else { return "Continue" }
        return LocalizedStringKey(String(format: L("Subscribe for %@"), p.localizedPriceString + " / " + p.periodUnitText))
    }
    private func billingLine(_ p: Package) -> String {
        let billed = String(format: L("%@ billed every %@, renews automatically."), p.localizedPriceString, p.periodUnitText)
        if let t = p.trialText { return billed + " " + String(format: L("Starts after the %@."), t.lowercased()) }
        return billed
    }
}

private struct PlanRow: View {
    let package: Package
    let isSelected: Bool
    let tap: () -> Void
    var body: some View {
        Button(action: tap) {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(isSelected ? Theme.primary : Theme.ink.opacity(0.35))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(package.periodLabel).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                        if package.packageType == .annual {
                            Text("BEST VALUE").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.primary).foregroundStyle(Theme.onPrimary).clipShape(Capsule())
                        }
                    }
                    if let t = package.trialText { Text(t).font(.caption2).foregroundStyle(Theme.ink.opacity(0.55)) }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(package.localizedPriceString).font(.title2.weight(.heavy)).foregroundStyle(Theme.ink)
                    if package.packageType == .annual, let wk = package.storeProduct.localizedPricePerWeek {
                        Text(String(format: L("%@ / week"), wk)).font(.caption2).foregroundStyle(Theme.ink.opacity(0.5))
                    }
                }
            }
            .padding(16)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(isSelected ? Theme.primary : Theme.ink.opacity(0.12), lineWidth: isSelected ? 2.5 : 1))
        }
        .buttonStyle(.plain)
    }
}

/// "How your free trial works" – reduces trial anxiety.
private struct TrialTimeline: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            row("lock.open.fill", "Today", "Get full access to everything.")
            row("bell.fill", "Day 2", "We remind you before your trial ends.")
            row("star.fill", "Day 3", "Your subscription starts. Cancel anytime before.")
        }
        .frame(maxWidth: .infinity, alignment: .leading).themedCard()
    }
    private func row(_ icon: String, _ t: String, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(Theme.onPrimary).frame(width: 30, height: 30).background(Theme.primary).clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(t)).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                Text(LocalizedStringKey(s)).font(.caption).foregroundStyle(Theme.ink.opacity(0.65))
            }
        }
    }
}

extension Package {
    var periodUnitText: String {
        switch packageType {
        case .weekly: return L("week")
        case .monthly: return L("month")
        case .annual: return L("year")
        case .sixMonth: return L("6 months")
        case .threeMonth: return L("3 months")
        default: return periodLabel.lowercased()
        }
    }
}
