import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var ads: AdManager
    @State private var tab = Self.initialTab
    var body: some View {
        TabView(selection: $tab) {
            TodayView().tabItem { Label("Today", systemImage: "sun.max") }.tag(0)
            ProgramsView().tabItem { Label("Programs", systemImage: "sparkles") }.tag(1)
            LibraryView().tabItem { Label("Library", systemImage: "square.grid.2x2") }.tag(2)
            ProgressTabView().tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }.tag(3)
            ProfileView().tabItem { Label("Me", systemImage: "heart.circle") }.tag(4)
        }
        .onChange(of: tab) { _, _ in ads.trigger(.navigation) }
        .sheet(isPresented: $ads.showUpsell) { PaywallView() }
    }

    /// `-tab N` launch argument (used for screenshots).
    private static var initialTab: Int {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }
}

/// Gate for premium content: shows the paywall when needed.
struct PremiumGate: ViewModifier {
    @EnvironmentObject var purchases: PurchaseManager
    @Binding var showPaywall: Bool
    func body(content: Content) -> some View {
        content.sheet(isPresented: $showPaywall) { PaywallView() }
    }
}
