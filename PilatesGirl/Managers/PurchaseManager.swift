import Foundation
import Combine
import RevenueCat

/// RevenueCat subscriptions. Offering "default" should contain
/// $rc_annual ($49.99, 3-day trial), $rc_monthly ($9.99) and optionally $rc_weekly.
@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    @Published private(set) var isPremium = false
    @Published private(set) var packages: [Package] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let cacheKey = "pg_isPremium"
    private var configured = false

    private init() {
        isPremium = UserDefaults.standard.bool(forKey: cacheKey)
    }

    static var hasValidKey: Bool { !AppConfig.revenueCatAPIKey.contains("REPLACE") }

    func configure() {
        guard !configured, Self.hasValidKey else {
            #if DEBUG
            if !Self.hasValidKey { print("RevenueCat disabled: set AppConfig.revenueCatAPIKey") }
            #endif
            return
        }
        configured = true
        #if DEBUG
        Purchases.logLevel = .warn
        #endif
        Purchases.configure(withAPIKey: AppConfig.revenueCatAPIKey)
        Task { await refresh() ; await loadOfferings() }
        Task {
            for await info in Purchases.shared.customerInfoStream {
                self.apply(info)
            }
        }
    }

    private func apply(_ info: CustomerInfo) {
        isPremium = info.entitlements[AppConfig.entitlementID]?.isActive == true
        UserDefaults.standard.set(isPremium, forKey: cacheKey)
    }

    func refresh() async {
        guard configured else { return }
        if let info = try? await Purchases.shared.customerInfo() { apply(info) }
    }

    func loadOfferings() async {
        guard configured else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let offerings = try await Purchases.shared.offerings()
            let pkgs = offerings.current?.availablePackages ?? []
            // Annual first, then monthly, then weekly.
            let order: [PackageType] = [.annual, .monthly, .weekly]
            packages = pkgs.sorted { (order.firstIndex(of: $0.packageType) ?? 9) < (order.firstIndex(of: $1.packageType) ?? 9) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @discardableResult
    func purchase(_ package: Package) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if !result.userCancelled { apply(result.customerInfo) }
            return isPremium
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func restore() async {
        guard configured else { errorMessage = L("Purchases are not configured yet."); return }
        isLoading = true
        defer { isLoading = false }
        do {
            apply(try await Purchases.shared.restorePurchases())
            if !isPremium { errorMessage = L("No active subscription found.") }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    #if DEBUG
    /// Lets you preview premium screens in the Simulator before RevenueCat is set up.
    func debugTogglePremium() { isPremium.toggle() }
    #endif
}

extension Package {
    var periodLabel: String {
        switch packageType {
        case .annual: return L("Yearly")
        case .monthly: return L("Monthly")
        case .weekly: return L("Weekly")
        case .lifetime: return L("Lifetime")
        default: return storeProduct.localizedTitle
        }
    }
    var periodUnit: String {
        switch packageType {
        case .annual: return L("year")
        case .monthly: return L("month")
        case .weekly: return L("week")
        default: return storeProduct.localizedTitle
        }
    }
    var trialText: String? {
        guard let intro = storeProduct.introductoryDiscount, intro.paymentMode == .freeTrial else { return nil }
        let p = intro.subscriptionPeriod
        let unit: String
        switch p.unit {
        case .day: unit = L("day")
        case .week: unit = L("week")
        case .month: unit = L("month")
        case .year: unit = L("year")
        @unknown default: unit = ""
        }
        return String(format: L("%d-%@ free trial"), p.value, unit)
    }
}
