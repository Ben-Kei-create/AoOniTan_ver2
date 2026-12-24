import SwiftUI

struct HomeView: View {
    @Binding var path: [Route]
    @Environment(QuestionBank.self) private var bank
    @Environment(ProgressStore.self) private var store

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                Picker("級", selection: $store.grade) {
                    ForEach(Grade.allCases) { grade in
                        Text(grade.title).tag(grade)
                    }
                }
                .pickerStyle(.segmented)

                dailyCard

                if let error = bank.loadError {
                    Text(error).foregroundStyle(Ao.miss)
                }

                HStack(spacing: 12) {
                    smallTile(title: "道場", subtitle: "形ごとに稽古", symbol: "figure.martial.arts") {
                        path.append(.dojo)
                    }
                    smallTile(title: "なかま", subtitle: "今日の結果を比べる", symbol: "person.2.fill") {
                        path.append(.friends)
                    }
                }

                let weak = DailyPlanner.weak(bank: bank, store: store, grade: store.grade)
                if !weak.isEmpty {
                    Button {
                        path.append(.quiz(QuizConfig(mode: .weak, grade: store.grade)))
                    } label: {
                        AoCard {
                            HStack {
                                Image(systemName: "bandage.fill").foregroundStyle(Ao.miss)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("苦手のおさらい")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Ao.ink)
                                    Text("まちがえた \(weak.count) 問を、青オニがもう一度")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Ao.inkSoft)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Ao.sky)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                masteryCard
            }
            .padding(20)
        }
        .background(Ao.background.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { path.append(.settings) } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel("設定")
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            AoOniFace(mood: .smug, size: 58)
            VStack(alignment: .leading, spacing: 2) {
                Text("AoOniTan")
                    .font(Ao.title(32))
                    .foregroundStyle(Ao.deep)
                Text("笑ってるうちに、漢字が身につく。")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Ao.inkSoft)
                Text("Learn kanji while you're busy laughing.")
                    .font(Ao.english(12))
                    .foregroundStyle(Ao.sky)
            }
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var dailyCard: some View {
        let streak = store.currentStreak()
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 12) {
                Text("今日の青オニ戦")
                    .font(Ao.title(24))
                    .foregroundStyle(.white)
                if let record = store.todayRecord() {
                    Text("\(record.grade.title)　\(record.score) / \(record.marks.count)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    MarkRow(marks: record.marks, total: record.marks.count, size: 20)
                    Text("青オニ「\(record.oniLine)」")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                    HStack(spacing: 10) {
                        ShareLink(item: ShareCard.text(record: record, streak: streak, nickname: store.nickname)) {
                            Label("シェア", systemImage: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Capsule().fill(.white))
                                .foregroundStyle(Ao.deep)
                        }
                        Button {
                            path.append(.quiz(QuizConfig(mode: .practice, grade: store.grade)))
                        } label: {
                            Label("もう10問", systemImage: "plus")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Capsule().stroke(.white, lineWidth: 1.5))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Text("毎日10問。1分で終わる。なかまと同じ問題で勝負。")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                    Button {
                        path.append(.quiz(QuizConfig(mode: .daily, grade: store.grade)))
                    } label: {
                        Text("\(store.grade.title)で勝負する")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.deep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 16).fill(.white))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)

            if streak > 0 {
                Label("\(streak)", systemImage: "flame.fill")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(Ao.sky)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.15)))
                    .padding(14)
                    .accessibilityLabel("\(streak)日連続")
            }
        }
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Ao.hero))
        .shadow(color: Ao.deep.opacity(0.3), radius: 16, x: 0, y: 8)
    }

    private var masteryCard: some View {
        let all = bank.questions(grade: store.grade)
        let ratio = store.mastery(of: all)
        return AoCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(store.grade.title)の身につき度")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Ao.ink)
                ProgressView(value: ratio)
                    .tint(Ao.blue)
                Text("\(Int(ratio * 100))%（\(all.count)問中）・\(store.grade.levelNote)")
                    .font(.system(size: 12))
                    .foregroundStyle(Ao.inkSoft)
            }
        }
    }

    private func smallTile(title: String, subtitle: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AoCard(padding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Ao.blue)
                    Text(title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Ao.ink)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Ao.inkSoft)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
