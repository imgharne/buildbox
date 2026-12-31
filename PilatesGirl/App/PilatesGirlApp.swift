import SwiftUI

@main
struct PilatesGirlApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @StateObject private var store = UserStore.shared
    @StateObject private var purchases = PurchaseManager.shared
    @StateObject private var ads = AdManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    static var poseGridPage: Int? {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if a.contains("-poseGrid") { return a.contains("-page2") ? 1 : 0 }
        #endif
        return nil
    }

    init() {
        // Screenshot / UI-test hooks:  -demoData  -skipOnboarding  -premium
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-demoData") { DemoData.seed(UserStore.shared) }
        if args.contains("-skipOnboarding") { UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding") }
        #if DEBUG
        if args.contains("-premium") && !PurchaseManager.shared.isPremium { PurchaseManager.shared.debugTogglePremium() }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let page = Self.poseGridPage {
                    #if DEBUG
                    PoseGridView(page: page)
                    #endif
                } else if ProcessInfo.processInfo.arguments.contains("-playDemo") {
                    WorkoutPlayerView(request: PlayRequest(workout: ProgramCatalog.bellyReset.dayBuilder(0)))
                } else if hasCompletedOnboarding && purchases.isPremium {
                    MainTabView()
                } else if hasCompletedOnboarding {
                    // Hard paywall: no free tier. Lapsed subscribers land here too.
                    PaywallView(context: .hard)
                } else {
                    OnboardingFlow()
                }
            }
            .environmentObject(store)
            .environmentObject(purchases)
            .environmentObject(ads)
            .tint(Theme.rose)
            .onChange(of: scenePhase) { _, phase in if phase == .active { ads.appBecameActive() } }
        }
    }
}
