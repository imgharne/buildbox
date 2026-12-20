import SwiftUI

struct StudyView: View {
    @EnvironmentObject var store: QuizStore
    @State private var mode: QuizMode?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ReadinessCard()
                    if let q = store.questionOfTheDay {
                        Button { mode = .single(q) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Question of the day", systemImage: "sun.max.fill").font(.caption.bold()).foregroundStyle(Theme.coral)
                                Text(q.q).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(3).multilineTextAlignment(.leading)
                            }.frame(maxWidth: .infinity, alignment: .leading).themedCard()
                        }.buttonStyle(.plain)
                    }
                    HStack(spacing: 12) {
                        modeTile("Quick 10", "bolt.fill", Theme.primary) { mode = .quick }
                        modeTile("Exam simulation", "timer", Theme.ink) { mode = .exam }
                    }
                    HStack(spacing: 12) {
                        modeTile("Weak areas", "target", Theme.coral) { mode = .weak }
                        modeTile("Bookmarks", "bookmark.fill", Theme.good) { mode = .bookmarks }
                    }
                    Text("Client Needs categories").font(Theme.display(17)).foregroundStyle(Theme.ink).padding(.top, 6)
                    ForEach(Category.allCases) { c in
                        Button { mode = .category(c) } label: { CategoryRow(category: c) }.buttonStyle(.plain)
                    }
                    Text("NCLEX® is a registered trademark of the National Council of State Boards of Nursing (NCSBN). This app is not affiliated with or endorsed by NCSBN. Questions are original practice items for study only.")
                        .font(.caption2).foregroundStyle(Theme.ink.opacity(0.5)).padding(.top, 8)
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Study")
            .fullScreenCover(item: Binding(get: { mode.map { ModeBox(mode: $0) } }, set: { mode = $0?.mode })) { box in
                QuizView(mode: box.mode)
            }
        }
    }

    private func modeTile(_ t: LocalizedStringKey, _ icon: String, _ color: Color, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.title2).foregroundStyle(color)
                Text(t).font(.subheadline.bold()).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
            }.frame(maxWidth: .infinity, minHeight: 74, alignment: .leading).themedCard()
        }.buttonStyle(.plain)
    }
}

struct ModeBox: Identifiable { let mode: QuizMode; var id: Int { mode.hashValue } }

struct ReadinessCard: View {
    @EnvironmentObject var store: QuizStore
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(Theme.onPrimary.opacity(0.2), lineWidth: 12)
                    Circle().trim(from: 0, to: CGFloat(store.readiness) / 100).stroke(Theme.onPrimary, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(store.readiness)").font(Theme.display(30)).foregroundStyle(Theme.onPrimary)
                        Text("ready").font(.caption2.bold()).foregroundStyle(Theme.onPrimary.opacity(0.8))
                    }
                }.frame(width: 104, height: 104)
                VStack(alignment: .leading, spacing: 8) {
                    stat("\(store.answeredCount)/\(store.questions.count)", "questions done")
                    stat(store.overallAccuracy.map { "\(Int($0 * 100))%" } ?? "–", "accuracy")
                    stat("\(store.streak)", "day streak 🔥")
                }
            }
            if let d = store.examDate {
                let days = max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: d).day ?? 0)
                Label(String(format: L("%d days until your exam"), days), systemImage: "calendar").font(.footnote.bold()).foregroundStyle(Theme.onPrimary)
            }
            ECGLine().stroke(Theme.onPrimary.opacity(0.45), lineWidth: 1.5).frame(height: 26)
        }
        .padding(18).background(Theme.primary).clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
    }
    private func stat(_ v: String, _ l: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(v).font(.headline.monospacedDigit()).foregroundStyle(Theme.onPrimary)
            Text(l).font(.caption).foregroundStyle(Theme.onPrimary.opacity(0.8))
        }
    }
}

struct CategoryRow: View {
    @EnvironmentObject var store: QuizStore
    let category: Category
    var body: some View {
        let qs = store.questions(in: category)
        let acc = store.accuracy(qs)
        HStack(spacing: 14) {
            Image(systemName: category.icon).font(.title3).foregroundStyle(Theme.primary).frame(width: 44, height: 44).background(Theme.bg).clipShape(Circle())
            VStack(alignment: .leading, spacing: 6) {
                Text(category.title).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                ProgressView(value: acc ?? 0).tint(acc.map { $0 < 0.65 ? Theme.coral : Theme.good } ?? Theme.primary)
            }
            Text(acc.map { "\(Int($0 * 100))%" } ?? "\(qs.count) Q").font(.footnote.bold().monospacedDigit()).foregroundStyle(Theme.ink.opacity(0.7)).frame(width: 44, alignment: .trailing)
        }
        .themedCard()
    }
}
