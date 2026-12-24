import SwiftUI

struct QuizView: View {
    let config: QuizConfig
    @Binding var path: [Route]

    @Environment(QuestionBank.self) private var bank
    @Environment(ProgressStore.self) private var store
    @State private var session: QuizSession?

    var body: some View {
        ZStack {
            Ao.background.ignoresSafeArea()
            if let session {
                if session.phase == .finished {
                    ResultView(session: session, path: $path)
                } else if let q = session.current {
                    QuestionScreen(session: session, question: q)
                        .id(q.id)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .opacity))
                }
            } else {
                ProgressView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: session?.index)
        .navigationTitle(config.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear(perform: start)
    }

    private func start() {
        guard session == nil else { return }
        let questions: [Question]
        switch config.mode {
        case .daily:
            questions = DailyPlanner.daily(bank: bank, grade: config.grade)
        case .practice:
            questions = DailyPlanner.practice(bank: bank, store: store, grade: config.grade)
        case .dojo(let kind):
            questions = DailyPlanner.practice(bank: bank, store: store, grade: config.grade, kind: kind)
        case .weak:
            questions = DailyPlanner.weak(bank: bank, store: store, grade: config.grade)
        }
        let store = self.store
        session = QuizSession(config: config, questions: questions) { q, correct in
            store.record(q, correct: correct)
        }
    }
}

/// 1問の画面
private struct QuestionScreen: View {
    let session: QuizSession
    let question: Question
    @Environment(ProgressStore.self) private var store

    private var isFeedback: Bool {
        if case .feedback = session.phase { return true }
        return false
    }

    private var wasCorrect: Bool {
        if case .feedback(let correct) = session.phase { return correct }
        return false
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    MarkRow(marks: session.marks, total: session.questions.count, size: 14)
                    Spacer()
                    Text("\(session.index + 1)/\(session.questions.count)")
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .foregroundStyle(Ao.inkSoft)
                }

                HStack(spacing: 8) {
                    Label(question.kind.title, systemImage: question.kind.symbol)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Ao.ice))
                        .foregroundStyle(Ao.deep)
                    Text(question.grade.title)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Ao.inkSoft)
                }

                Text(instruction)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Ao.inkSoft)

                promptCard

                if session.phase == .pickCorrect {
                    Text("見つけた！じゃあ正しい字は？")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Ao.blue)
                }

                if showChoices {
                    choiceList
                }

                if isFeedback {
                    FeedbackPanel(question: question, correct: wasCorrect, oniLine: session.oniLine,
                                  isLast: session.isLast) {
                        session.next()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(20)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: session.phase)
        .sensoryFeedback(trigger: session.phase) { _, new in
            if case .feedback(let correct) = new { return correct ? .success : .error }
            return nil
        }
    }

    private var instruction: String {
        if question.kind == .goji && session.phase == .pickCorrect { return "正しい字を選べ" }
        return question.kind.instruction
    }

    private var showChoices: Bool {
        if question.kind == .goji {
            return session.phase == .pickCorrect || isFeedback
        }
        return true
    }

    private var promptCard: some View {
        let units = RubyMarkup.units(question.prompt)
        return AoCard {
            VStack(alignment: .leading, spacing: 12) {
                RubyText(
                    markup: question.prompt,
                    showRuby: store.showRuby,
                    size: 22,
                    targetReading: (question.kind == .yomi && isFeedback) ? question.answer : nil,
                    tappable: question.kind == .goji && session.phase == .answering,
                    selectedID: question.kind == .goji ? session.tappedUnitID : nil,
                    correctID: (question.kind == .goji && session.phase != .answering) ? session.wrongUnitID(in: units) : nil,
                    onTap: { session.tap($0) }
                )
                if store.showEnglish && !question.en.isEmpty {
                    Text(question.en)
                        .font(Ao.english(14))
                        .foregroundStyle(Ao.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var choiceList: some View {
        let columns = question.kind == .jukugo
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(session.choices, id: \.self) { choice in
                Button {
                    session.choose(choice)
                } label: {
                    Text(question.label(for: choice))
                        .font(.system(size: question.kind == .jukugo ? 15 : 22,
                                      weight: .bold, design: question.kind == .yomi ? .rounded : .default))
                        .foregroundStyle(textColor(for: choice))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: question.kind == .jukugo ? 44 : 64,
                               alignment: question.kind == .jukugo ? .leading : .center)
                        .padding(.horizontal, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(fillColor(for: choice))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Ao.sky.opacity(0.35), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .disabled(isFeedback)
            }
        }
    }

    private func fillColor(for choice: String) -> Color {
        guard isFeedback else { return .white }
        if choice == question.answer { return Ao.hit.opacity(0.22) }
        if choice == session.selectedChoice { return Ao.miss.opacity(0.18) }
        return .white
    }

    private func textColor(for choice: String) -> Color {
        guard isFeedback else { return Ao.ink }
        if choice == question.answer { return Ao.deep }
        return Ao.inkSoft
    }
}

/// 答え合わせ
private struct FeedbackPanel: View {
    let question: Question
    let correct: Bool
    let oniLine: String
    let isLast: Bool
    let onNext: () -> Void

    var body: some View {
        AoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    AoOniFace(mood: correct ? .shocked : .smug, size: 46)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(correct ? "正解" : "ざんねん")
                            .font(Ao.title(22))
                            .foregroundStyle(correct ? Ao.blue : Ao.miss)
                        Text(oniLine)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(Ao.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Divider()
                HStack(alignment: .firstTextBaseline) {
                    Text("答え")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Ao.inkSoft)
                    Text(answerText)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Ao.deep)
                }
                if !question.note.isEmpty {
                    Text(question.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Ao.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(isLast ? "結果を見る" : "次へ", action: onNext)
                    .buttonStyle(AoPrimaryButtonStyle())
                    .padding(.top, 4)
            }
        }
    }

    private var answerText: String {
        switch question.kind {
        case .goji:
            return "\(question.wrong ?? "")→\(question.answer)"
        case .jukugo:
            return JukugoType.label(for: question.answer)
        default:
            return question.answer
        }
    }
}
