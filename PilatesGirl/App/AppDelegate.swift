import UIKit
import GoogleMobileAds

/// AdMob must start before any ad loads; RevenueCat is configured here too.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        PurchaseManager.shared.configure()

        if !AdManager.hardPaywall && AdMobConfiguration.hasApplicationIdentifier {
            MobileAds.shared.start { _ in
                Task { @MainActor in AdManager.shared.startLoadingAds() }
            }
        }
        return true
    }
}
