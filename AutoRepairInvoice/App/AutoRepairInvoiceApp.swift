import SwiftUI

@main
struct AutoRepairInvoiceApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var purchases = PurchaseManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    init() {
        // CI / screenshots: -skipOnboarding  -onboarding  -premium (Debug)  -demoData  -tab N  -showPaywall
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-skipOnboarding") { UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding") }
        if args.contains("-onboarding") { UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding") }
        #if DEBUG
        if args.contains("-premium") && !PurchaseManager.shared.isPremium { PurchaseManager.shared.debugTogglePremium() }
        #endif
        AppSupport.launch(args: args)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding && purchases.isPremium && !ProcessInfo.processInfo.arguments.contains("-showPaywall") {
                    MainTabView()
                } else if hasCompletedOnboarding {
                    // Hard paywall: no free tier. Lapsed subscribers land here too.
                    PaywallView(context: .hard)
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(purchases)
            .modifier(AppEnvironment())
        }
    }
}
