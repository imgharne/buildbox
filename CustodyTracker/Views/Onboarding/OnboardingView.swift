import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var done = false
    @State private var page = OnboardingView.startPage
    static var startPage: Int {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-step"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }
    private var pages: [OnboardingPage] { AppConfig.onboardingPages }

    var body: some View {
        VStack(spacing: 20) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 22) {
                        Spacer(minLength: 10)
                        OnboardingArt(index: i).frame(maxHeight: 340)
                        Text(LocalizedStringKey(pages[i].title)).font(Theme.display(30)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                        Text(LocalizedStringKey(pages[i].text)).font(.body).foregroundStyle(Theme.ink.opacity(0.7))
                            .multilineTextAlignment(.center).padding(.horizontal, 28)
                        Spacer(minLength: 10)
                    }
                    .padding(.horizontal, 20).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            HStack(spacing: 8) {
                ForEach(pages.indices, id: \.self) { i in
                    Capsule().fill(i == page ? Theme.primary : Theme.ink.opacity(0.18)).frame(width: i == page ? 22 : 8, height: 8)
                }
            }
            ThemedButton(title: page == pages.count - 1 ? "Get started" : "Continue") {
                if page < pages.count - 1 { withAnimation { page += 1 } } else { done = true }
            }
            .padding(.horizontal, 24).padding(.bottom, 16)
        }
        .background(Theme.bg.ignoresSafeArea())
    }
}

struct OnboardingPage { let title: String; let text: String }
