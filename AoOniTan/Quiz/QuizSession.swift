import Foundation
import Observation

/// どの出題で始めるか
struct QuizConfig: Hashable {
    enum Mode: Hashable {
        case daily            // 今日の青オニ戦（1日1回、シェアできる）
        case practice         // もう10問
        case dojo(QuestionKind)
        case weak             // まちがえた問題
    }
    let mode: Mode
    let grade: Grade

    var title: String {
        switch mode {
        case .daily: return "今日の青オニ戦"
        case .practice: return "もう10問"
        case .dojo(let kind): return kind.dojoName
        case .weak: return "苦手のおさらい"
        }
    }
}

@Observable
final class QuizSession {
    enum Phase: Equatable {
        case answering
        /// 誤字訂正で、まちがった字を見つけたあと
        case pickCorrect
        case feedback(correct: Bool)
        case finished
    }

    let config: QuizConfig
    let questions: [Question]
    private(set) var index = 0
    private(set) var marks: [Bool] = []
    private(set) var phase: Phase = .answering
    private(set) var choices: [String] = []
    private(set) var selectedChoice: String?
    /// 誤字訂正でタップした単位
    private(set) var tappedUnitID: Int?
    private(set) var oniLine = ""

    @ObservationIgnored private let onAnswer: (Question, Bool) -> Void

    init(config: QuizConfig, questions: [Question], onAnswer: @escaping (Question, Bool) -> Void) {
        self.config = config
        self.questions = questions
        self.onAnswer = onAnswer
        prepareChoices()
        if questions.isEmpty { phase = .finished }
    }

    var current: Question? { index < questions.count ? questions[index] : nil }
    var score: Int { marks.filter { $0 }.count }
    var isLast: Bool { index >= questions.count - 1 }

    func choose(_ choice: String) {
        guard let q = current else { return }
        switch phase {
        case .answering where q.kind != .goji, .pickCorrect:
            selectedChoice = choice
            finish(q, correct: choice == q.answer)
        default:
            break
        }
    }

    /// 書き取りを手書きで答えたとき（自動判定か自己判定）
    func answerHandwritten(correct: Bool) {
        guard let q = current, phase == .answering else { return }
        selectedChoice = correct ? q.answer : nil
        finish(q, correct: correct)
    }

    /// 誤字訂正：文の中の字をタップ
    func tap(_ unit: RubyUnit) {
        guard let q = current, q.kind == .goji, phase == .answering else { return }
        tappedUnitID = unit.id
        if let wrong = q.wrong, unit.base.contains(wrong) {
            phase = .pickCorrect
        } else {
            finish(q, correct: false)
        }
    }

    /// 誤字訂正の正解の単位（答え合わせで示す）
    func wrongUnitID(in units: [RubyUnit]) -> Int? {
        guard let wrong = current?.wrong else { return nil }
        return units.first { $0.base.contains(wrong) }?.id
    }

    func next() {
        guard phase != .finished else { return }
        if isLast {
            phase = .finished
            return
        }
        index += 1
        selectedChoice = nil
        tappedUnitID = nil
        phase = .answering
        prepareChoices()
    }

    private func finish(_ q: Question, correct: Bool) {
        marks.append(correct)
        onAnswer(q, correct)
        let seed = Int(StableHash.of(q.id + "\(marks.count)") % 997)
        oniLine = OniLines.pick(correct ? OniLines.hit(config.grade) : OniLines.miss(config.grade), seed: seed)
        phase = .feedback(correct: correct)
    }

    private func prepareChoices() {
        guard let q = current else { choices = []; return }
        choices = q.kind.keepsChoiceOrder ? q.choices : q.choices.shuffled()
    }

    func finalLine() -> String {
        OniLines.pick(OniLines.final(config.grade, score: score, total: questions.count), seed: score)
    }
}
