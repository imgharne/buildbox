import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @AppStorage("hasCompletedOnboarding") private var onboarded = true
    @AppStorage("pg_reminderHour") private var reminderHour = 8
    @State private var showPaywall = false
    @State private var shareImage: Image?
    @State private var newEmoji = ""

    private let outfits = ["Matcha set", "Pink ribbed set", "Cream leggings", "Lavender flare", "Black & bows"]
    private let emojiChoices = ["🎀", "🧘‍♀️", "🍵", "🌸", "🤍", "🫧", "🍓", "✨", "🌷", "🥥", "💧", "🩰"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    profileHeader
                    moodBoard
                    shareCard
                    NavigationLink { ChallengesView() } label: {
                        HStack { Label("Lose Weight Together", systemImage: "person.3.fill"); Spacer(); Image(systemName: "chevron.right") }
                            .font(.headline).foregroundStyle(Theme.ink).card()
                    }
                    settings
                    BannerAdView()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Me")
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .task { renderShareCard() }
    }

    private var profileHeader: some View {
        HStack(spacing: 16) {
            StreakFlower(streak: store.streak, size: 84)
            VStack(alignment: .leading, spacing: 4) {
                Text(store.quiz.name.isEmpty ? L("Pilates girl") : store.quiz.name).font(.system(.title2, design: .serif).bold())
                Text(String(format: L("%d sessions · %d min"), store.sessions.count, store.totalMinutes)).foregroundStyle(.secondary)
                if purchases.isPremium { PremiumBadge() } else {
                    Button("Go Premium") { showPaywall = true }.font(.footnote.bold())
                }
            }
            Spacer()
        }
        .card()
    }

    private var moodBoard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("My aesthetic").font(.headline)
            Picker("Outfit of the day", selection: $store.outfit) {
                ForEach(outfits, id: \.self) { Text(LocalizedStringKey($0)).tag($0) }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                ForEach(store.moodBoard, id: \.self) { e in
                    Text(e).font(.system(size: 34)).frame(maxWidth: .infinity, minHeight: 64)
                        .background(Theme.blush.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 16))
                        .onTapGesture { store.moodBoard.removeAll { $0 == e } }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(emojiChoices.filter { !store.moodBoard.contains($0) }, id: \.self) { e in
                        Button(e) { if store.moodBoard.count < 8 { store.moodBoard.append(e) } }.font(.title2)
                    }
                }
            }
        }
        .card()
    }

    private var shareCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Share your progress").font(.headline)
            ProgressShareCard(store: store).frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 22))
            if let shareImage {
                ShareLink(item: shareImage, preview: SharePreview("Pilates Girl", image: shareImage)) {
                    Label("Share to TikTok / Instagram", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).tint(Theme.rose)
            }
        }
        .card()
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Settings").font(.headline)
            Stepper(String(format: L("Gentle reminder at %d:00"), reminderHour), value: $reminderHour, in: 5...22)
                .onChange(of: reminderHour) { _, h in NotificationManager.schedule(hour: h) }
            Stepper(String(format: L("Water goal: %d glasses"), store.waterGoal), value: $store.waterGoal, in: 4...14)
            Button("Restore purchases") { Task { await purchases.restore() } }
            Button("Retake the quiz") { onboarded = false }
            Link("Privacy policy", destination: AppConfig.privacyURL)
            Text("Pilates Girl is not medical advice. Consult your doctor before starting, especially if pregnant or injured.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .card()
    }

    @MainActor private func renderShareCard() {
        let r = ImageRenderer(content: ProgressShareCard(store: store).frame(width: 1080 / 3, height: 1920 / 3))
        r.scale = 3
        if let ui = r.uiImage { shareImage = Image(uiImage: ui) }
    }
}

/// Story-sized (9:16) shareable card.
struct ProgressShareCard: View {
    @ObservedObject var store: UserStore
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.blush, Theme.lavender], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                Text(store.moodBoard.prefix(4).joined(separator: " ")).font(.title)
                StreakFlower(streak: store.streak, size: 110)
                Text(String(format: L("%d-day streak"), store.streak)).font(.system(.title, design: .serif).bold()).foregroundStyle(Theme.ink)
                Text(String(format: L("%d sessions · %d min"), store.sessions.count, store.totalMinutes)).foregroundStyle(Theme.ink.opacity(0.8))
                Text("pilates girl era ✨").font(.headline).foregroundStyle(Theme.deepRose)
            }
            .padding()
        }
    }
}
