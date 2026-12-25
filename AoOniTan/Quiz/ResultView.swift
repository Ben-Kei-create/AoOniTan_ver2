import SwiftUI

struct ResultView: View {
    let session: QuizSession
    @Binding var path: [Route]
    @Environment(ProgressStore.self) private var store
    @Environment(QuestionBank.self) private var bank
    @State private var shareImage: Image?
    /// 通知のおすすめは一度答えたら二度と出さない
    @AppStorage("ao.reminderOfferAnswered") private var reminderAsked = false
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

    private func charmNote(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(Ao.deep)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Ao.ice))
    }

    /// 今日の青オニ戦のあと、明日の通知をワンタップで
    private var reminderOffer: some View {
        AoCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("明日も夜に、青オニがせかしに行こうか？")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Ao.deep)
                Text("終えた日は来ません。時刻は設定で変えられます。")
                    .font(.system(size: 13))
                    .foregroundStyle(Ao.inkSoft)
                HStack(spacing: 10) {
                    Button("\(store.reminderHour)時にせかして") {
                        Task {
                            let ok = await Reminder.requestPermission()
                            withAnimation(Motion.panel) {
                                store.reminderOn = ok
                                reminderAsked = true
                            }
                            AppSync.refresh(bank: bank, store: store)
                        }
                    }
                    .buttonStyle(AoPrimaryButtonStyle())
                    Button("いらない") {
                        withAnimation(Motion.panel) { reminderAsked = true }
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Ao.inkSoft)
                    .frame(minWidth: 88, minHeight: 44)
                    .contentShape(Rectangle())
                }
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                AoOniFace(mood: resultMood, size: 180)
                    .padding(.top, 4)

                Text("\(session.score) / \(session.questions.count)")
                    .font(Ao.title(48))
                    .foregroundStyle(Ao.deep)
                    .accessibilityLabel("\(session.questions.count)問中\(session.score)問正解")

                MarkRow(marks: session.marks, total: session.questions.count, size: 22)
                    .accessibilityHidden(true)   // 上の点数と同じことを二度読まないように

                Text("青オニ「\(session.finalLine())」")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Ao.ink)
                    .multilineTextAlignment(.center)

                if isDaily, let record = store.todayRecord() {
                    AoCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("なかまに送る")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Ao.deep)
                            Text("LINEなどで、送りたい人にだけ。")
                                .font(.system(size: 13))
                                .foregroundStyle(Ao.inkSoft)
                            if let image = shareImage {
                                image
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: 220)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .shadow(color: Ao.deep.opacity(0.18), radius: 10, y: 6)
                                    .frame(maxWidth: .infinity)
                                ShareLink(item: image,
                                          message: Text(ShareCard.text(record: record,
                                                                       streak: store.currentStreak(),
                                                                       nickname: store.nickname)),
                                          preview: SharePreview("今日の青オニ戦", image: image)) {
                                    Label("画像でシェア", systemImage: "photo")
                                }
                                .buttonStyle(AoPrimaryButtonStyle())
                            }
                            ShareLink(item: ShareCard.text(record: record,
                                                           streak: store.currentStreak(),
                                                           nickname: store.nickname)) {
                                Label("文字だけでシェア", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(Ao.deep)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                            }
                        }
                    }
                    if store.currentStreak() > 0 {
                        Label("青い炎 \(store.currentStreak())日連続", systemImage: "flame.fill")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.blue)
                    }
                    if store.charmUsedToday() {
                        charmNote("お守りが、昨日のお休みから青い炎を守った。", symbol: "shield.lefthalf.filled")
                    }
                    if store.charmEarnedToday() {
                        charmNote("\(ProgressStore.charmEvery)日続いたので、お守りをひとつもらった。1日休んでも炎が消えない。", symbol: "gift.fill")
                    }
                }

                if isDaily && !store.reminderOn && !reminderAsked {
                    reminderOffer
                        .transition(.opacity.combined(with: .offset(y: 8)))
                }

                if case .dojo = session.config.mode {
                    Button("道場へもどる") { path.removeLast() }
                        .buttonStyle(AoPrimaryButtonStyle())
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
            if isDaily, !session.questions.isEmpty, store.todayRecord() == nil {
                store.finishDaily(grade: session.config.grade, marks: session.marks, oniLine: line,
                                  featuredID: session.questions.first?.id)
                AppSync.refresh(bank: bank, store: store)
            }
        }
        .task {
            // シェア画像は、画面がふわっと出る動きが終わってから作る（動きがカクつかないように）
            guard isDaily, shareImage == nil else { return }
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            if let record = store.todayRecord() {
                shareImage = AppSync.shareImage(bank: bank, store: store, record: record)
            }
        }
    }
}
