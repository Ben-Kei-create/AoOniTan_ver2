import SwiftUI

/// 道場：形ごとに10問ずつ稽古する（OniTan の道場を引きつぐ）
struct DojoView: View {
    @Binding var path: [Route]
    @Environment(QuestionBank.self) private var bank
    @Environment(ProgressStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(store.grade.title)の道場")
                    .font(Ao.title(24))
                    .foregroundStyle(Ao.deep)
                Text(store.grade.isKids
                     ? "もんだいの しゅるいごとに れんしゅうできるよ。"
                     : "本番の大問ごとに稽古できる。青オニは\(store.grade.oniPersona)モード。")
                    .font(.system(size: 13))
                    .foregroundStyle(Ao.inkSoft)

                ForEach(bank.kinds(in: store.grade)) { kind in
                    let list = bank.questions(grade: store.grade, kind: kind)
                    Button {
                        path.append(.quiz(QuizConfig(mode: .dojo(kind), grade: store.grade)))
                    } label: {
                        AoCard(padding: 14) {
                            HStack(spacing: 14) {
                                Image(systemName: kind.symbol)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(Ao.hero))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(kind.dojoName)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Ao.ink)
                                    Text("\(kind.title)・\(list.count)問")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Ao.inkSoft)
                                    ProgressView(value: store.mastery(of: list))
                                        .tint(Ao.blue)
                                }
                                Image(systemName: "chevron.right").foregroundStyle(Ao.sky)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(Ao.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { AdBannerView() }
        .navigationTitle("道場")
    }
}
