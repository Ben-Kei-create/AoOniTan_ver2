import SwiftUI

struct ResultView: View {
    let session: QuizSession
    @Binding var path: [Route]
    @Environment(ProgressStore.self) private var store
    @State private var line = ""
    @State private var saved = false

    private var isDaily: Bool { session.config.mode == .daily }

    /// 全問正解は炎を持って笑う、7割以上は驚く、それ以外はすまし顔
    private var resultMood: AoOniFace.Mood {
        let total = max(session.questions.count, 1)
        if session.score == total { return .happy }
        if Double(session.score) / Double(total) >= 0.7 { return .shocked }
        return .smug
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                AoOniFace(mood: resultMood, size: 180)
                    .padding(.top, 4)

                Text("\(session.score) / \(session.questions.count)")
                    .font(Ao.title(48))
                    .foregroundStyle(Ao.deep)

                MarkRow(marks: session.marks, total: session.questions.count, size: 22)

                Text("青オニ「\(line)」")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Ao.ink)
                    .multilineTextAlignment(.center)

                if isDaily, let record = store.todayRecord() {
                    AoCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("なかまに送る")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Ao.deep)
                            Text("答えは入りません。LINEなどで、送りたい人にだけ。")
                                .font(.system(size: 13))
                                .foregroundStyle(Ao.inkSoft)
                            ShareLink(item: ShareCard.text(record: record,
                                                           streak: store.currentStreak(),
                                                           nickname: store.nickname)) {
                                Label("結果をシェア", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(AoPrimaryButtonStyle())
                        }
                    }
                    if store.currentStreak() > 0 {
                        Label("青い炎 \(store.currentStreak())日連続", systemImage: "flame.fill")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.blue)
                    }
                }

                Button("ホームへ") { path.removeAll() }
                    .buttonStyle(AoPrimaryButtonStyle())
            }
            .padding(20)
        }
        .onAppear {
            guard !saved else { return }
            saved = true
            line = session.finalLine()
            if isDaily, store.todayRecord() == nil {
                store.finishDaily(grade: session.config.grade, marks: session.marks, oniLine: line)
            }
        }
    }
}
