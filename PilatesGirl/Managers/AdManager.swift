import SwiftUI
import UIKit
import Combine
import GoogleMobileAds

enum AdMobConfiguration {
    static var hasApplicationIdentifier: Bool {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String else { return false }
        return !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

@MainActor
final class AdManager: NSObject, ObservableObject {
    static let shared = AdManager()

    @Published var isRewardedReady = false
    /// Set after an interstitial closes: the UI shows the paywall ("Remove ads").
    @Published var showUpsell = false

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    private var appOpenAd: AppOpenAd?
    private var started = false
    private var rewardDelegate: RewardDelegate?
    private var interstitialDelegate: InterstitialDelegate?

    // Frequency caps (keep within AdMob policy: natural breaks only, no back-to-back ads)
    private var lastFullScreenAd = Date.distantPast
    private let interstitialCooldown: TimeInterval = 45
    private let appOpenCooldown: TimeInterval = 20 * 60
    private var lastAppOpen = Date.distantPast
    private var interstitialsShown = 0
    private var navigationCount = 0

    private override init() { super.init() }

    /// Hard paywall (v1.1): no free tier, so ads are switched off completely (no AdMob start, no tracking).
    static let hardPaywall = true
    var adsEnabled: Bool { !Self.hardPaywall && AdMobConfiguration.hasApplicationIdentifier && !PurchaseManager.shared.isPremium }

    func startLoadingAds() {
        guard !Self.hardPaywall, AdMobConfiguration.hasApplicationIdentifier, !started else { return }
        started = true
        loadInterstitial()
        loadRewarded()
        loadAppOpen()
    }

    // MARK: Interstitial
    func loadInterstitial() {
        InterstitialAd.load(with: AdUnitIDs.interstitial, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("Interstitial failed: \(error.localizedDescription)"); return }
                self?.interstitialAd = ad
            }
        }
    }

    /// Natural break points. Every call is a chance to show an interstitial (subject to the cooldown).
    enum Placement { case workoutFinished, paywallClosed, itemSaved, navigation }

    func trigger(_ placement: Placement) {
        guard adsEnabled else { return }
        if placement == .navigation {
            navigationCount += 1
            guard navigationCount % 3 == 0 else { return }   // every 3rd tab / screen change
        }
        showInterstitial()
    }

    /// Kept for existing call sites.
    func workoutFinished() { trigger(.workoutFinished) }

    private func showInterstitial() {
        guard Date().timeIntervalSince(lastFullScreenAd) > interstitialCooldown,
              let ad = interstitialAd, let vc = UIApplication.topViewController else {
            if interstitialAd == nil { loadInterstitial() }
            return
        }
        let d = InterstitialDelegate { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.interstitialDelegate = nil
                self.interstitialsShown += 1
                // After every 2nd interstitial, offer the ad-free Premium.
                if self.interstitialsShown % 2 == 0 { self.showUpsell = true }
            }
        }
        interstitialDelegate = d
        ad.fullScreenContentDelegate = d
        ad.present(from: vc)
        lastFullScreenAd = Date()
        interstitialAd = nil
        loadInterstitial()
    }

    // MARK: App Open (on return to the app)
    func loadAppOpen() {
        AppOpenAd.load(with: AdUnitIDs.appOpen, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("AppOpen failed: \(error.localizedDescription)"); return }
                self?.appOpenAd = ad
            }
        }
    }

    func appBecameActive() {
        guard adsEnabled, UserDefaults.standard.bool(forKey: "hasCompletedOnboarding"),
              Date().timeIntervalSince(lastAppOpen) > appOpenCooldown,
              Date().timeIntervalSince(lastFullScreenAd) > interstitialCooldown else { return }
        guard let ad = appOpenAd, let vc = UIApplication.topViewController, vc.presentedViewController == nil else {
            if appOpenAd == nil { loadAppOpen() }
            return
        }
        lastAppOpen = Date(); lastFullScreenAd = Date()
        ad.present(from: vc)
        appOpenAd = nil
        loadAppOpen()
    }

    // MARK: Rewarded
    func loadRewarded() {
        RewardedAd.load(with: AdUnitIDs.rewarded, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("Rewarded failed: \(error.localizedDescription)"); self?.isRewardedReady = false; return }
                self?.rewardedAd = ad
                self?.isRewardedReady = ad != nil
            }
        }
    }

    /// Shows a rewarded ad; completion(true) only if the reward was earned.
    func showRewarded(completion: @escaping (Bool) -> Void) {
        guard let ad = rewardedAd, let vc = UIApplication.topViewController else {
            loadRewarded(); completion(false); return
        }
        let delegate = RewardDelegate { [weak self] earned in
            Task { @MainActor in
                self?.rewardDelegate = nil
                completion(earned)
            }
        }
        rewardDelegate = delegate
        ad.fullScreenContentDelegate = delegate
        ad.present(from: vc) { delegate.earned = true }
        lastFullScreenAd = Date()
        rewardedAd = nil
        isRewardedReady = false
        loadRewarded()
    }
}

private final class RewardDelegate: NSObject, FullScreenContentDelegate {
    var earned = false
    private let done: (Bool) -> Void
    private var finished = false
    init(done: @escaping (Bool) -> Void) { self.done = done }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { finish() }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { finish() }
    private func finish() { guard !finished else { return }; finished = true; done(earned) }
}

private final class InterstitialDelegate: NSObject, FullScreenContentDelegate {
    private let dismissed: () -> Void
    init(dismissed: @escaping () -> Void) { self.dismissed = dismissed }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { dismissed() }
}

extension UIApplication {
    static var topViewController: UIViewController? {
        var vc = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
        while let presented = vc?.presentedViewController { vc = presented }
        return vc
    }
}

/// Banner shown to free users only.
struct BannerAdView: View {
    @EnvironmentObject var purchases: PurchaseManager
    var body: some View {
        if !purchases.isPremium && AdMobConfiguration.hasApplicationIdentifier {
            BannerRepresentable().frame(width: 320, height: 50).frame(maxWidth: .infinity)
        }
    }
}

private struct BannerRepresentable: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdUnitIDs.banner
        banner.rootViewController = UIApplication.topViewController
        banner.load(Request())
        return banner
    }
    func updateUIView(_ uiView: BannerView, context: Context) {}
}
