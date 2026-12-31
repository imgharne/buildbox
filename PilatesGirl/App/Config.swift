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
