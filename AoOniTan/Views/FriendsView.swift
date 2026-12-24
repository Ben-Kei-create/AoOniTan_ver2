import SwiftUI

/// なかま：送ってもらった結果を貼ると、今日の順位が並ぶ。データは端末の中だけ。
struct FriendsView: View {
    @Environment(ProgressStore.self) private var store
    @State private var board = FriendBoard()
    @State private var pasted = ""
    @State private var message: String?

    private var today: String { DayKey.short(for: Date()) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("なかまの今日")
                    .font(Ao.title(24))
                    .foregroundStyle(Ao.deep)
                Text("ランキングは全国じゃなくて、送り合った人だけ。サーバーには何も送りません。")
                    .font(.system(size: 13))
                    .foregroundStyle(Ao.inkSoft)

                AoCard {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(rows) { row in
                            HStack {
                                Text(row.name)
                                    .font(.system(size: 15, weight: row.isMe ? .heavy : .semibold, design: .rounded))
                                    .foregroundStyle(row.isMe ? Ao.blue : Ao.ink)
                                Text(row.grade)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Ao.inkSoft)
                                Spacer()
                                Text("\(row.score)/\(row.total)")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(Ao.deep)
                            }
                        }
                        if rows.isEmpty {
                            Text("まだだれもいない。まずは自分が今日の青オニ戦を。")
                                .font(.system(size: 13))
                                .foregroundStyle(Ao.inkSoft)
                        }
                    }
                }

                AoCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("届いた結果を貼りつけ")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.ink)
                        TextEditor(text: $pasted)
                            .frame(minHeight: 110)
                            .scrollContentBackground(.hidden)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Ao.ice))
                        Button("取りこむ") {
                            let n = board.add(from: pasted)
                            message = n > 0 ? "\(n)件取りこんだ" : "AoOniTan の結果が見つからなかった"
                            if n > 0 { pasted = "" }
                        }
                        .buttonStyle(AoPrimaryButtonStyle())
                        if let message {
                            Text(message)
                                .font(.system(size: 13))
                                .foregroundStyle(Ao.inkSoft)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Ao.background.ignoresSafeArea())
        .navigationTitle("なかま")
    }

    private struct Row: Identifiable {
        let id: String
        let name: String
        let grade: String
        let score: Int
        let total: Int
        let isMe: Bool
    }

    private var rows: [Row] {
        var result = board.entries(for: today).map {
            Row(id: $0.id, name: $0.name, grade: $0.gradeTitle, score: $0.score, total: $0.total, isMe: false)
        }
        if let mine = store.todayRecord() {
            let name = store.nickname.isEmpty ? "自分" : store.nickname
            result.append(Row(id: "me", name: name, grade: mine.grade.title,
                              score: mine.score, total: mine.marks.count, isMe: true))
        }
        return result.sorted { $0.score > $1.score }
    }
}
