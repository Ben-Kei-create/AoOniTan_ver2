import SwiftUI

struct HomeView: View {
    @Binding var path: [Route]
    @Environment(QuestionBank.self) private var bank
    @Environment(ProgressStore.self) private var store
    @State private var shareImage: Image?

    private var shareLabel: some View {
        Label("シェア", systemImage: "square.and.arrow.up")
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(Capsule().fill(.white))
            .foregroundStyle(Ao.deep)
    }

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                GradeSelector(selection: $store.grade)

                dailyCard

                if let error = bank.loadError {
                    Text(error).foregroundStyle(Ao.miss)
                }

                rowButton(title: "道場", symbol: "figure.martial.arts", tint: Ao.blue) {
                    path.append(.dojo)
                }

                let weak = DailyPlanner.weak(bank: bank, store: store, grade: store.grade)
                if !weak.isEmpty {
                    rowButton(title: "復習", symbol: "arrow.counterclockwise", tint: Ao.miss) {
                        path.append(.quiz(QuizConfig(mode: .weak, grade: store.grade)))
                    }
                }

                masteryCard
            }
            .padding(20)
        }
        .background(Ao.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { AdBannerView() }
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
        Text("AoOniTan")
            .font(Ao.title(34))
            .foregroundStyle(Ao.deep)
            .padding(.top, 4)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    @ViewBuilder
    private var dailyCard: some View {
        let streak = store.currentStreak()
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 12) {
                Text("青オニ戦")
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
                        .padding(.trailing, 76)
                    HStack(spacing: 10) {
                        Group {
                            if let image = shareImage {
                                ShareLink(item: image,
                                          message: Text(ShareCard.text(record: record, streak: streak, nickname: store.nickname)),
                                          preview: SharePreview("今日の青オニ戦", image: image)) { shareLabel }
                            } else {
                                ShareLink(item: ShareCard.text(record: record, streak: streak, nickname: store.nickname)) { shareLabel }
                            }
                        }
                        .task(id: record) {
                            shareImage = AppSync.shareImage(bank: bank, store: store, record: record)
                        }
                        Button {
                            path.append(.quiz(QuizConfig(mode: .practice, grade: store.grade)))
                        } label: {
                            Label("もう10問", systemImage: "plus")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .padding(.horizontal, 14).padding(.vertical, 12)
                                .background(Capsule().stroke(.white, lineWidth: 1.5))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    if store.canCharmSave() {
                        Text("昨日はお休み。お守りが青い炎を守ってる。今日やれば続くよ。")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Button {
                        path.append(.quiz(QuizConfig(mode: .daily, grade: store.grade)))
                    } label: {
                        Text("開始")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.deep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)

            if streak > 0 {
                HStack(spacing: 3) {
                    Image("LaunchFlame").resizable().frame(width: 22, height: 22)
                    Text("\(streak)")
                    if store.charms > 0 {
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.system(size: 12, weight: .bold))
                            .padding(.leading, 4)
                    }
                }
                    .accessibilityElement(children: .ignore)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.15)))
                    .padding(14)
                    .accessibilityLabel(store.charms > 0 ? "\(streak)日連続、お守り\(store.charms)つ" : "\(streak)日連続")
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let record = store.todayRecord() {
                AoOniFace(mood: record.score == record.marks.count ? .happy : .smug, size: 92)
                    .offset(x: -6, y: 10)
                    .allowsHitTesting(false)   // 絵の透明な部分が「もう10問」のタップを横取りしないように
                    .accessibilityHidden(true)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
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
                Text("定着度")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Ao.ink)
                ProgressView(value: ratio)
                    .tint(Ao.blue)
                Text("\(Int(ratio * 100))%（\(all.count)問中）")
                    .font(.system(size: 12))
                    .foregroundStyle(Ao.inkSoft)
            }
        }
    }

    private func rowButton(title: String, symbol: String, tint: Color,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AoCard(padding: 16) {
                HStack(spacing: 14) {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(tint)
                        .frame(width: 28)
                    Text(title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Ao.ink)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Ao.sky)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

/// 級の切り替え。10の級を横にスクロールして選ぶ。選んだ級は真ん中に寄る。
struct GradeSelector: View {
    @Binding var selection: Grade
    @Namespace private var pill

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(Grade.allCases) { grade in
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                selection = grade
                                proxy.scrollTo(grade, anchor: .center)
                            }
                        } label: {
                            Text(grade.title)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(selection == grade ? Color.white : Ao.deep)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .frame(minHeight: 44)
                                .background {
                                    if selection == grade {
                                        Capsule().fill(Ao.blue).matchedGeometryEffect(id: "pill", in: pill)
                                    }
                                }
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .id(grade)
                        .accessibilityAddTraits(selection == grade ? .isSelected : [])
                    }
                }
                .padding(4)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .background(Capsule().fill(Color.white))
            .overlay(Capsule().stroke(Ao.sky.opacity(0.3), lineWidth: 1))
            .clipShape(Capsule())
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
    }
}
