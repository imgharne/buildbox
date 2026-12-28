import SwiftUI

enum AppSupport {
    @MainActor static func launch(args: [String]) { if args.contains("-demoData") { CostStore.shared.loadDemo() } }
    @MainActor static func deleteAllData() { CostStore.shared.deleteAll() }
}

struct AppEnvironment: ViewModifier {
    @StateObject private var store = CostStore.shared
    func body(content: Content) -> some View { content.environmentObject(store).preferredColorScheme(.light).tint(Theme.accent) }
}

struct MainTabView: View {
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()
    var body: some View {
        TabView(selection: $tab) {
            ProductsView().tabItem { Label(LocalizedStringKey(AppKind.productsTitle), systemImage: AppKind.productIcon) }.tag(0)
            PantryView().tabItem { Label(LocalizedStringKey(AppKind.pantryTitle), systemImage: AppKind.pantryIcon) }.tag(1)
            if let t = AppKind.toolTitle { ToolView().tabItem { Label(LocalizedStringKey(t), systemImage: AppKind.toolIcon) }.tag(2) }
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
    }
}

struct AppSettingsSections: View {
    var body: some View {
        Section("Pricing") {
            NavigationLink { PricingSettingsView() } label: { Label("Hourly rate, overhead & markup", systemImage: "slider.horizontal.3") }
        }
    }
}

struct PaywallHero: View { var body: some View { AppMark(size: 170) } }

struct OnboardingArt: View {
    let index: Int
    var body: some View {
        switch index {
        case 0: OnboardingDemo(kind: 0)
        case 1: OnboardingDemo(kind: 1)
        default: AppMark(size: 170)
        }
    }
}

/// Small static illustration built from the demo data.
struct OnboardingDemo: View {
    let kind: Int
    var body: some View {
        let d = AppKind.demo()
        let s = CostStore.shared
        VStack(alignment: .leading, spacing: 10) {
            if kind == 0 {
                ForEach(d.materials.prefix(4)) { m in
                    HStack { Text(verbatim: m.name).font(.subheadline.weight(.semibold)); Spacer(); Text(verbatim: "\(m.packPrice.formatted(.currency(code: "USD"))) / \(m.packSize.formatted()) \(m.unit.label)").font(Theme.mono(12)).foregroundStyle(Theme.dim) }
                }
            } else if let p = d.products.first {
                Text(verbatim: p.name).font(.headline)
                let mat = p.usages.reduce(0.0) { acc, u in acc + (d.materials.first { $0.id == u.materialID }?.cost(u.amount, u.unit) ?? 0) }
                HStack { Text(LocalizedStringKey(AppKind.materialsTitle)); Spacer(); Text(verbatim: mat.formatted(.currency(code: "USD"))).font(Theme.mono(14)) }
                HStack { Text("Your time"); Spacer(); Text(verbatim: (p.laborMinutes / 60 * d.settings.hourlyRate).formatted(.currency(code: "USD"))).font(Theme.mono(14)) }
                Divider()
                HStack { Text(LocalizedStringKey(AppKind.priceLabel)).font(.headline); Spacer(); Text(verbatim: "✓").font(Theme.display(22)).foregroundStyle(Theme.accent) }
            }
        }
        .foregroundStyle(Theme.ink).frame(width: 300).padding(16).panel()
        .onAppear { _ = s }
    }
}
