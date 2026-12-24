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
                        .transition(.softRise)
                } else {
                    QuizStage(session: session)
                        .transition(.opacity)
                }
            } else {
                ProgressView()
            }
        }
        .animation(Motion.page, value: session?.phase == .finished)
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

// MARK: - 動きの決まりごと

enum Motion {
    /// 問題の入れかわり
    static let page = Animation.smooth(duration: 0.55, extraBounce: 0.02)
    /// 答え合わせのパネル
    static let panel = Animation.spring(response: 0.48, dampingFraction: 0.86)
    /// 押したときの手ごたえ
    static let press = Animation.spring(response: 0.26, dampingFraction: 0.7)
}

/// ずれながら、ぼかしながら入れかわる
private struct DriftBlur: ViewModifier {
    let x: CGFloat
    let blur: CGFloat
    let opacity: Double
    let scale: CGFloat

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .offset(x: x)
            .blur(radius: blur)
            .opacity(opacity)
    }
}

extension AnyTransition {
    /// 次の問題：右から少しだけ寄ってきて、前の問題は左へ溶けていく
    static var questionDrift: AnyTransition {
        .asymmetric(
            insertion: .modifier(active: DriftBlur(x: 44, blur: 8, opacity: 0, scale: 0.985),
                                 identity: DriftBlur(x: 0, blur: 0, opacity: 1, scale: 1)),
            removal: .modifier(active: DriftBlur(x: -36, blur: 8, opacity: 0, scale: 0.985),
                               identity: DriftBlur(x: 0, blur: 0, opacity: 1, scale: 1))
        )
    }

    /// 結果画面：下からふわっと
    static var softRise: AnyTransition {
        .modifier(active: DriftBlur(x: 0, blur: 10, opacity: 0, scale: 0.97),
                  identity: DriftBlur(x: 0, blur: 0, opacity: 1, scale: 1))
        .combined(with: .offset(y: 24))
    }
}

// MARK: - 出題の舞台（進み具合は固定、問題だけが入れかわる）

private struct QuizStage: View {
    let session: QuizSession

    private var feedbackCorrect: Bool? {
        if case .feedback(let correct) = session.phase { return correct }
        return nil
    }

    var body: some View {
        VStack(spacing: 0) {
            QuizProgress(marks: session.marks, index: session.index, total: session.questions.count)
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            ZStack {
                if let q = session.current {
                    QuestionScreen(session: session, question: q)
                        .id(q.id)
                        .transition(.questionDrift)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .clipped()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ZStack {
                if let correct = feedbackCorrect, let q = session.current {
                    FeedbackPanel(question: q, correct: correct, isLast: session.isLast) {
                        withAnimation(Motion.page) { session.next() }
                    }
                    .id(q.id)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Motion.panel, value: feedbackCorrect != nil)
        }
        .sensoryFeedback(trigger: session.phase) { _, new in
            if case .feedback(let correct) = new { return correct ? .success : .error }
            if new == .pickCorrect { return .selection }
            return nil
        }
    }
}

/// 上の進み具合。今の問題だけ横に伸びる。
private struct QuizProgress: View {
    let marks: [Bool]
    let index: Int
    let total: Int

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(color(at: i))
                    .frame(width: i == index ? 26 : 10, height: 8)
            }
            Spacer(minLength: 8)
            Text("\(min(index + 1, total))/\(total)")
                .font(.system(.footnote, design: .rounded).weight(.bold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(Ao.inkSoft)
        }
        .animation(Motion.page, value: index)
        .animation(Motion.press, value: marks.count)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(total)問中\(min(index + 1, total))問目")
    }

    private func color(at i: Int) -> Color {
        if i < marks.count { return marks[i] ? Ao.blue : Ao.miss.opacity(0.55) }
        if i == index { return Ao.sky }
        return Ao.ice
    }
}

// MARK: - 1問の画面

private struct QuestionScreen: View {
    let session: QuizSession
    let question: Question
    @Environment(ProgressStore.self) private var store
    @State private var shake: CGFloat = 0

    private var isFeedback: Bool {
        if case .feedback = session.phase { return true }
        return false
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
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
                    .foregroundStyle(question.kind == .goji && session.phase == .pickCorrect ? Ao.blue : Ao.inkSoft)
                    .contentTransition(.opacity)
                    .animation(Motion.panel, value: session.phase)

                promptCard

                if question.kind == .kaki && session.phase == .answering {
                    answerModePicker
                }

                if usesHandwriting && session.phase == .answering {
                    HandwritingPad(answer: question.answer) { correct in
                        withAnimation(Motion.panel) { session.answerHandwritten(correct: correct) }
                    }
                    .transition(.opacity.combined(with: .offset(y: 12)))
                } else if showChoices {
                    choiceGrid
                        .transition(.opacity.combined(with: .offset(y: 12)))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .animation(Motion.panel, value: showChoices)
            .animation(Motion.panel, value: usesHandwriting)
        }
        .scrollDisabled(usesHandwriting && session.phase == .answering)
        .scrollIndicators(.hidden)
        .onChange(of: session.phase) { _, new in
            if case .feedback(false) = new {
                withAnimation(.linear(duration: 0.4)) { shake += 1 }
            }
        }
    }

    /// 書き取りを手書きで答えるか
    private var usesHandwriting: Bool {
        question.kind == .kaki && store.handwriting
    }

    /// 手書き／選ぶ の切り替え
    private var answerModePicker: some View {
        HStack(spacing: 6) {
            modeButton("手で書く", symbol: "pencil.tip", on: store.handwriting) { store.handwriting = true }
            modeButton("えらぶ", symbol: "square.grid.2x2", on: !store.handwriting) { store.handwriting = false }
        }
        .padding(4)
        .background(Capsule().fill(Ao.ice))
    }

    private func modeButton(_ title: String, symbol: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(Motion.press) { action() }
        } label: {
            Label(title, systemImage: symbol)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(on ? Color.white : Color.clear))
                .foregroundStyle(on ? Ao.deep : Ao.inkSoft)
        }
        .buttonStyle(.plain)
    }

    private var instruction: String {
        if question.kind == .goji && session.phase == .pickCorrect { return "見つけた。じゃあ正しい字は？" }
        return question.instruction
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
                if question.kind == .bushu, let kanji = question.kanji {
                    bushuTile(kanji)
                }
                if question.kind == .shikibetsu {
                    ShikibetsuWords(prompt: question.prompt, fill: isFeedback ? question.answer : nil)
                } else {
                RubyText(
                    markup: question.prompt,
                    showRuby: store.showRuby,
                    size: 22,
                    targetReading: (question.kind == .yomi && isFeedback) ? question.answer : nil,
                    targetReadings: (question.kind == .onkun && isFeedback) ? question.answer.components(separatedBy: "・") : nil,
                    blankFill: ((question.kind == .yoji || question.kind == .taigi) && isFeedback) ? question.answer : nil,
                    highlight: question.kind == .bushu ? question.kanji : nil,
                    tappable: question.kind == .goji && session.phase == .answering,
                    selectedID: question.kind == .goji ? session.tappedUnitID : nil,
                    correctID: (question.kind == .goji && session.phase != .answering) ? session.wrongUnitID(in: units) : nil,
                    onTap: { unit in withAnimation(Motion.panel) { session.tap(unit) } }
                )
                .animation(Motion.panel, value: isFeedback)
                }
                if store.showEnglish && !question.en.isEmpty {
                    Text(question.en)
                        .font(Ao.english(14))
                        .foregroundStyle(Ao.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// 部首の問題の漢字。文とは分けて大きく出す。
    private func bushuTile(_ kanji: String) -> some View {
        HStack {
            Spacer()
            Text(kanji)
                .font(.system(size: 84, weight: .bold))
                .foregroundStyle(Ao.deep)
                .frame(width: 128, height: 128)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Ao.ice))
                .accessibilityLabel("漢字 \(kanji)")
            Spacer()
        }
        .padding(.bottom, 4)
    }

    private var choiceGrid: some View {
        let columns = (question.kind == .jukugo || question.kind == .onkun)
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Array(session.choices.enumerated()), id: \.element) { i, choice in
                Button {
                    withAnimation(Motion.panel) { session.choose(choice) }
                } label: {
                    choiceLabel(choice, index: i)
                }
                .buttonStyle(ChoiceButtonStyle())
                .disabled(isFeedback)
                .modifier(Shake(animatableData: choice == session.selectedChoice && choice != question.answer ? shake : 0))
            }
        }
    }

    /// 本番のマークシートと同じく、ア〜オの記号をつける形
    private var usesKanaMarks: Bool {
        [.doukun, .bushu, .shikibetsu].contains(question.kind)
    }

    private func choiceLabel(_ choice: String, index: Int) -> some View {
        let isAnswer = isFeedback && choice == question.answer
        let isMiss = isFeedback && choice == session.selectedChoice && choice != question.answer
        let dimmed = isFeedback && !isAnswer && !isMiss
        let marks = ["ア", "イ", "ウ", "エ", "オ"]
        return HStack(spacing: 8) {
            if usesKanaMarks && index < marks.count {
                Text(marks[index])
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Ao.sky)
            }
            Text(question.label(for: choice))
                .font(.system(size: question.kind == .jukugo ? 15 : (question.kind == .onkun ? 19 : 22),
                              weight: .bold, design: question.kind == .yomi ? .rounded : .default))
                .multilineTextAlignment(.leading)
            if isAnswer {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .foregroundStyle(isAnswer ? Ao.deep : (dimmed ? Ao.inkSoft.opacity(0.6) : Ao.ink))
        .frame(maxWidth: .infinity, minHeight: question.kind == .jukugo ? 46 : 66,
               alignment: question.kind == .jukugo ? .leading : .center)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isAnswer ? Ao.hit.opacity(0.20) : (isMiss ? Ao.miss.opacity(0.16) : Color.white))
                .shadow(color: Ao.deep.opacity(dimmed ? 0 : 0.07), radius: 8, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isAnswer ? Ao.hit : Ao.sky.opacity(0.28), lineWidth: isAnswer ? 1.5 : 1)
        )
        .scaleEffect(dimmed ? 0.97 : 1)
        .opacity(dimmed ? 0.7 : 1)
    }
}

/// 押すと少し沈む
private struct ChoiceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.02 : 0)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// まちがえた選択肢を小さく横にふるわせる
private struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        let x = 6 * sin(animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}

// MARK: - 答え合わせ（下からせり上がる）

private struct FeedbackPanel: View {
    let question: Question
    let correct: Bool
    let isLast: Bool
    let onNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(correct ? "正解" : "ざんねん")
                    .font(Ao.title(24))
                    .foregroundStyle(correct ? Ao.blue : Ao.miss)
                Text(answerText)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Ao.deep)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            if !question.note.isEmpty {
                Text(question.note)
                    .font(.system(size: 14))
                    .foregroundStyle(Ao.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(isLast ? "結果を見る" : "次へ", action: onNext)
                .buttonStyle(AoPrimaryButtonStyle())
                .padding(.top, 2)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(.ultraThickMaterial)
                .shadow(color: Ao.deep.opacity(0.14), radius: 20, x: 0, y: -6)
                .ignoresSafeArea(edges: .bottom)
        )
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


/// 漢字識別：□をふくむ熟語3つ。答え合わせのあとは□に答えを入れる。
private struct ShikibetsuWords: View {
    let prompt: String
    let fill: String?

    var body: some View {
        let words = prompt.components(separatedBy: "・")
        HStack(spacing: 14) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, word in
                HStack(spacing: 2) {
                    ForEach(Array(word.enumerated()), id: \.offset) { _, ch in
                        if ch == "□" {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(fill == nil ? Color.white : Ao.hit.opacity(0.18))
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(Ao.blue, style: StrokeStyle(lineWidth: 2, dash: fill == nil ? [4, 3] : []))
                                if let fill {
                                    Text(fill).font(.system(size: 26, weight: .heavy)).foregroundStyle(Ao.deep)
                                }
                            }
                            .frame(width: 34, height: 34)
                        } else {
                            Text(String(ch))
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(Ao.ink)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityLabel(prompt.replacingOccurrences(of: "□", with: "空欄"))
    }
}
