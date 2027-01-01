import SwiftUI
import AppTrackingTransparency
import GoogleMobileAds

@main
struct TimeTrackerApp: App {
    @StateObject private var viewModel = AppViewModel()
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab = 0
    @State private var tabSwitchCount = 0
    
    init() {
        // Delay AdMob init until after tracking request in a real scenario,
        // but here we init the SDK. We will control display via View.
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(selectedTab: $selectedTab)
                .environmentObject(viewModel)
                .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    requestTracking()
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .background {
                        viewModel.handleAppBackground()
                    }
                }
                .onChange(of: selectedTab) { _ in
                    handleTabSwitch()
                }
        }
    }
    
    func handleTabSwitch() {
        tabSwitchCount += 1
        if tabSwitchCount > 2 {
            if viewModel.isTrackingAuthorized {
                InterstitialAdManager.shared.showAd()
            }
            tabSwitchCount = 0
        }
    }
    
    func requestTracking() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ATTrackingManager.requestTrackingAuthorization { status in
                if status == .authorized || status == .denied || status == .restricted {
                    DispatchQueue.main.async {
                        viewModel.isTrackingAuthorized = true
                        MobileAds.shared.start(completionHandler: nil)
                    }
                }
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Binding var selectedTab: Int
    
    var body: some View {
        if !viewModel.hasSeenOnboarding {
            OnboardingView()
        } else {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    DashboardView()
                }
                .tabItem {
                    Label("Timer", systemImage: "timer")
                }
                .tag(0)
                
                NavigationStack {
                    HistoryView()
                }
                .tabItem {
                    Label("Reports", systemImage: "chart.bar")
                }
                .tag(1)
                
                NavigationStack {
                    SettingsView()
                }
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(2)
            }
        }
    }
}
