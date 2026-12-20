import SwiftUI

struct QuizView: View {
    @EnvironmentObject var store: QuizStore
    @Environment(\.dismiss) private var dismiss
    let mode: QuizMode
    @State private var list: [Question] = []
    @State private var index = 0
    @State private var picked: Set<Int> = []
    @State private var checked = false
    @State private var correct = 0
    @State private var finished = false
    @State private var start = Date()

    private var isExam: Bool { if case .exam = mode { return true }; return false }

    var body: some View {
        NavigationStack {
            Group {
                if list.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray").font(.system(size: 44)).foregroundStyle(Theme.primary)
                        Text(mode == .bookmarks ? "No bookmarked questions yet." : "Nothing to practice here yet.").foregroundStyle(Theme.ink.opacity(0.7))
                    }
                } else if finished {
                    ResultView(total: list.count, correct: correct, elapsed: Date().timeIntervalSince(start)) { dismiss() }
                } else {
                    question(list[index])
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.bg.ignoresSafeArea())
            .navigationTitle(mode.label).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                if !list.isEmpty && !finished {
                    ToolbarItem(placement: .principal) { Text("\(index + 1) / \(list.count)").font(.subheadline.monospacedDigit().bold()) }
                    ToolbarItem(placement: .primaryAction) {
                        let id = list[index].id
                        Button { if store.bookmarks.contains(id) { store.bookmarks.remove(id) } else { store.bookmarks.insert(id) } } label: {
                            Image(systemName: store.bookmarks.contains(id) ? "bookmark.fill" : "bookmark")
                        }
                    }
                }
            }
        }
        .tint(Theme.primary)
        .onAppear {
            list = store.build(mode)
            if ProcessInfo.processInfo.arguments.contains("-answered"), let q = list.first { picked = Set(q.a.prefix(1)); checked = true }
        }
    }

    private func question(_ q: Question) -> some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(index), total: Double(list.count)).tint(Theme.primary)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let c = Category(rawValue: q.c) { Label(c.title, systemImage: c.icon).font(.caption.bold()).foregroundStyle(Theme.primary) }
                    Text(q.q).font(.title3.weight(.semibold)).foregroundStyle(Theme.ink)
                    if q.isSATA { Text("Select all that apply.").font(.footnote.bold()).foregroundStyle(Theme.coral) }
                    ForEach(q.o.indices, id: \.self) { i in optionRow(q, i) }
                    if checked && !isExam {
                        let ok = Set(q.a) == picked
                        VStack(alignment: .leading, spacing: 8) {
                            Label(ok ? "Correct" : "Not quite", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill").font(.headline).foregroundStyle(ok ? Theme.good : Theme.coral)
                            Text("Rationale").font(.caption.bold()).foregroundStyle(Theme.ink.opacity(0.6))
                            Text(q.r).font(.subheadline).foregroundStyle(Theme.ink)
                        }.frame(maxWidth: .infinity, alignment: .leading).themedCard()
                    }
                }.padding(16)
            }
            ThemedButton(title: checked || isExam ? (index == list.count - 1 ? "Finish" : "Next question") : "Check answer", color: checked || isExam ? Theme.ink : Theme.primary) {
                if !checked && !isExam { check(q) } else { if isExam { check(q) }; next() }
            }
            .disabled(picked.isEmpty).opacity(picked.isEmpty ? 0.5 : 1)
            .padding(16)
        }
    }

    private func optionRow(_ q: Question, _ i: Int) -> some View {
        let sel = picked.contains(i)
        let showResult = checked && !isExam
        let isRight = q.a.contains(i)
        let border: Color = showResult ? (isRight ? Theme.good : (sel ? Theme.coral : Theme.ink.opacity(0.12))) : (sel ? Theme.primary : Theme.ink.opacity(0.12))
        return Button {
            guard !checked else { return }
            if q.isSATA { if sel { picked.remove(i) } else { picked.insert(i) } } else { picked = [i] }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: q.isSATA ? (sel ? "checkmark.square.fill" : "square") : (sel ? "largecircle.fill.circle" : "circle"))
                    .font(.title3).foregroundStyle(sel ? Theme.primary : Theme.ink.opacity(0.35))
                Text(q.o[i]).font(.body).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if showResult && isRight { Image(systemName: "checkmark").foregroundStyle(Theme.good) }
            }
            .padding(14).background(Theme.card).clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: sel || (showResult && isRight) ? 2 : 1))
        }.buttonStyle(.plain)
    }

    private func check(_ q: Question) {
        let ok = Set(q.a) == picked
        if ok { correct += 1 }
        store.record(q, correct: ok); checked = true
    }
    private func next() {
        if index < list.count - 1 { index += 1; picked = []; checked = false }
        else {
            store.sessions.insert(SessionRecord(mode: mode.label, total: list.count, correct: correct), at: 0)
            finished = true
        }
    }
}

struct ResultView: View {
    let total: Int; let correct: Int; let elapsed: TimeInterval; let done: () -> Void
    var body: some View {
        let pct = total == 0 ? 0 : Int(Double(correct) / Double(total) * 100)
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().stroke(Theme.primary.opacity(0.15), lineWidth: 16)
                Circle().trim(from: 0, to: CGFloat(pct) / 100).stroke(pct >= 70 ? Theme.good : Theme.coral, style: StrokeStyle(lineWidth: 16, lineCap: .round)).rotationEffect(.degrees(-90))
                Text("\(pct)%").font(Theme.display(40)).foregroundStyle(Theme.ink)
            }.frame(width: 180, height: 180)
            Text(String(format: L("%d of %d correct"), correct, total)).font(.title3.bold()).foregroundStyle(Theme.ink)
            Text(pct >= 70 ? "Great work. Keep this pace and review the rationales you missed." : "Good practice. Review the rationales and try your weak areas next.")
                .multilineTextAlignment(.center).foregroundStyle(Theme.ink.opacity(0.7)).padding(.horizontal, 30)
            Text(String(format: L("Time: %d min"), Int(elapsed / 60))).font(.footnote).foregroundStyle(Theme.ink.opacity(0.6))
            Spacer()
            ThemedButton(title: "Done", action: done).padding(16)
        }
    }
}
