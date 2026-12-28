import UIKit

/// RevenueCat is configured at launch. No ads, no tracking (hard paywall).
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        PurchaseManager.shared.configure()
        return true
    }
}
