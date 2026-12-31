import SwiftUI

/// "Lose Weight Together" (Худеем вместе) monthly challenges.
/// NOTE: leaderboard members are sample data until a backend (e.g. Firebase/CloudKit) is connected.
struct ChallengesView: View {
    @EnvironmentObject var store: UserStore
    @EnvironmentObject var purchases: PurchaseManager
    @AppStorage("pg_joinedChallenge") private var joined = false
    @AppStorage("pg_team") private var team = "Matcha Girls"
    @State private var showPaywall = false
    @State private var showChat = false

    private struct Member: Identifiable { let id = UUID(); let name: String; let points: Int; let team: String; let me: Bool }

    private var myPoints: Int {
        let cal = Calendar.current
        return store.sessions.filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }.reduce(0) { $0 + $1.minutes * 10 }
    }

    private var leaderboard: [Member] {
        var m = [
            Member(name: "Anya", points: 2140, team: "Matcha Girls", me: false),
            Member(name: "Sofia", points: 1890, team: "Pink Pilates", me: false),
            Member(name: "Dasha", points: 1620, team: "Matcha Girls", me: false),
            Member(name: "Lina", points: 1310, team: "Wall Queens", me: false),
            Member(name: "Kate", points: 980, team: "Pink Pilates", me: false),
        ]
        m.append(Member(name: store.quiz.name.isEmpty ? L("You") : store.quiz.name, points: myPoints, team: team, me: true))
        return m.sorted { $0.points > $1.points }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lose Weight Together").font(.system(.title, design: .serif).bold()).foregroundStyle(.white)
                    Text(Date.now.formatted(.dateTime.month(.wide)) + " · " + L("Monthly challenge")).foregroundStyle(.white.opacity(0.9))
                    Text("10 points per minute of pilates. Join a team and cheer each other on.").font(.footnote).foregroundStyle(.white.opacity(0.9))
                    if !joined {
                        Button { if purchases.isPremium { joined = true } else { showPaywall = true } } label: {
                            HStack { Text("Join the challenge"); if !purchases.isPremium { Image(systemName: "crown.fill") } }
                                .fontWeight(.semibold).padding(.horizontal, 20).padding(.vertical, 10)
                                .background(.white).foregroundStyle(Theme.deepRose).clipShape(Capsule())
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(20)
                .background(LinearGradient(colors: [Theme.deepRose, Theme.lavender], startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 26))

                if joined {
                    Picker("Team", selection: $team) {
                        ForEach(["Matcha Girls", "Pink Pilates", "Wall Queens"], id: \.self) { Text($0) }
                    }.pickerStyle(.segmented)
                }

                Text("Leaderboard").font(.headline)
                ForEach(Array(leaderboard.enumerated()), id: \.element.id) { i, m in
                    HStack(spacing: 12) {
                        Text(i < 3 ? ["🥇", "🥈", "🥉"][i] : "\(i + 1)").frame(width: 30)
                        Circle().fill(m.me ? Theme.rose : Theme.lavender).frame(width: 36, height: 36)
                            .overlay(Text(String(m.name.prefix(1))).foregroundStyle(.white).bold())
                        VStack(alignment: .leading) {
                            Text(m.name).fontWeight(m.me ? .bold : .regular)
                            Text(m.team).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(String(format: L("%d pts"), m.points)).bold()
                    }
                    .padding(12)
                    .background(m.me ? Theme.blush : .white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                if joined {
                    Button { showChat = true } label: {
                        Label("Buddy chat", systemImage: "bubble.left.and.bubble.right.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(Theme.rose)
                }
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Challenges")
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .sheet(isPresented: $showChat) { BuddyChatView(team: team) }
    }
}

struct BuddyChatView: View {
    let team: String
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var messages: [(String, Bool)] = [
        ("Anya: Did the wall pilates burn today, legs are shaking 😅", false),
        ("Dasha: 3 days streak! Who's joining tomorrow at 8?", false),
    ]
    var body: some View {
        NavigationStack {
            VStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { _, m in
                            Text(m.0).padding(12).background(m.1 ? Theme.rose : .white).foregroundStyle(m.1 ? .white : Theme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .frame(maxWidth: .infinity, alignment: m.1 ? .trailing : .leading)
                        }
                    }.padding()
                }
                HStack {
                    TextField(L("Cheer your team…"), text: $text).textFieldStyle(.roundedBorder)
                    Button { guard !text.isEmpty else { return }; messages.append((text, true)); text = "" } label: {
                        Image(systemName: "paperplane.fill")
                    }
                }.padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(team)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
