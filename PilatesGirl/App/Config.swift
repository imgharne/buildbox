import Foundation

/// ⚠️ Replace these before release.
enum AppConfig {
    /// RevenueCat → Project → API keys → Public iOS key (starts with "appl_").
    static let revenueCatAPIKey = "appl_NBaEAkETsVYQbBABWiAhefUMWIa"
    /// RevenueCat entitlement identifier attached to all premium products.
    static let entitlementID = "premium"

    static let privacyURL = URL(string: "https://sites.google.com/view/pilates-girl-wall-belly/privacy-policy")!
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

/// AdMob unit IDs. These are Google's TEST IDs — swap for your real ones before release.
enum AdUnitIDs {
    static let banner       = "ca-app-pub-9858468479932360/8403518360"
    static let interstitial = "ca-app-pub-9858468479932360/4927307787"
    static let rewarded     = "ca-app-pub-9858468479932360/9989042710"
    static let appOpen      = "ca-app-pub-9858468479932360/7175177112"
}
