import Foundation
import Testing
@testable import AoOniTan

/// onAnswer の呼ばれ方を記録する
@MainActor
final class AnswerLog {
    struct Entry: Equatable {
        let id: String
        let correct: Bool
    }
    private(set) var entries: [Entry] = []
    func add(_ q: Question, _ correct: Bool) { entries.append(Entry(id: q.id, correct: correct)) }
}

@MainActor
@Suite("出題の進み方（QuizSession）")
struct QuizSessionTests {

    private func makeSession(_ questions: [Question], grade: Grade = .g3, log: AnswerLog = AnswerLog()) -> QuizSession {
        QuizSession(config: QuizConfig(mode: .practice, grade: grade), questions: questions) { q, correct in
            log.add(q, correct)
        }
    }

    private var three: [Question] {
        [
            Fixtures.question(id: "q1", answer: "かんじ", choices: ["かんじ", "かんし", "がんじ", "かじ"]),
            Fixtures.question(id: "q2", answer: "あお", choices: ["あお", "あか", "しろ", "くろ"]),
            Fixtures.question(id: "q3", answer: "オニ", choices: ["オニ", "オノ", "アニ", "オバ"]),
        ]
    }

    @Test("問題がなければ最初から終わり")
    func emptySession() {
        let session = makeSession([])
        #expect(session.phase == .finished)
        #expect(session.current == nil)
        #expect(session.choices.isEmpty)
        #expect(session.score == 0)
    }

    @Test("始めは1問目・答える前・選択肢は問題と同じ組")
    func initialState() {
        let session = makeSession(three)
        #expect(session.index == 0)
        #expect(session.phase == .answering)
        #expect(session.current?.id == "q1")
        #expect(session.choices.sorted() == three[0].choices.sorted())
        #expect(session.marks.isEmpty)
        #expect(session.selectedChoice == nil)
        #expect(!session.isLast)
    }

    @Test("正解は○、不正解は×として数え、onAnswer に渡す")
    func countsCorrectAndWrong() {
        let log = AnswerLog()
        let session = makeSession(three, log: log)

        session.choose("かんじ")                 // q1 正解
        #expect(session.phase == .feedback(correct: true))
        #expect(session.selectedChoice == "かんじ")
        #expect(session.score == 1)
        session.next()

        session.choose("あか")                   // q2 不正解
        #expect(session.phase == .feedback(correct: false))
        #expect(session.score == 1)
        session.next()

        #expect(session.isLast)
        session.choose("オニ")                   // q3 正解
        #expect(session.marks == [true, false, true])
        #expect(session.score == 2)
        #expect(log.entries.map(\.id) == ["q1", "q2", "q3"])
        #expect(log.entries.map(\.correct) == [true, false, true])

        session.next()
        #expect(session.phase == .finished)
        #expect(session.current?.id == "q3")    // index は最後のまま
    }

    @Test("答え合わせの間は、もう一度選んでも数えない")
    func ignoresSecondChoice() {
        let log = AnswerLog()
        let session = makeSession(three, log: log)
        session.choose("かんし")
        session.choose("かんじ")
        #expect(session.marks == [false])
        #expect(session.selectedChoice == "かんし")
        #expect(log.entries.count == 1)
    }

    @Test("次へで選んだ答えが消え、選択肢が次の問題のものになる")
    func nextResetsState() {
        let session = makeSession(three)
        session.choose("かんじ")
        session.next()
        #expect(session.index == 1)
        #expect(session.phase == .answering)
        #expect(session.selectedChoice == nil)
        #expect(session.tappedUnitID == nil)
        #expect(session.choices.sorted() == three[1].choices.sorted())
    }

    @Test("終わったあとは next も choose も何もしない")
    func finishedIsTerminal() {
        let session = makeSession([three[0]])
        session.choose("かんじ")
        session.next()
        #expect(session.phase == .finished)
        session.next()
        session.choose("かんじ")
        #expect(session.phase == .finished)
        #expect(session.marks == [true])
    }

    @Test("答えたあとの青オニのセリフは、その級の正解／不正解のセリフから出る")
    func oniLineMatchesResult() {
        let session = makeSession(three, grade: .p2)
        #expect(session.oniLine.isEmpty)
        session.choose("かんじ")
        #expect(OniLines.hit(.p2).contains(session.oniLine))
        session.next()
        session.choose("あか")
        #expect(OniLines.miss(.p2).contains(session.oniLine))
    }

    @Test("最後のセリフは点数の段階のセリフから出る")
    func finalLine() {
        let session = makeSession(three)
        for q in three {
            session.choose(q.answer)
            session.next()
        }
        #expect(session.score == 3)
        #expect(OniLines.final(.g3, score: 3, total: 3).contains(session.finalLine()))
    }

    @Test("熟語の構成と音と訓は選択肢の順をかえない")
    func keepsOrderForSymbolKinds() {
        let jukugo = Fixtures.question(id: "j", kind: .jukugo, answer: "ウ", choices: ["ア", "イ", "ウ", "エ", "オ"])
        let onkun = Fixtures.question(id: "o", kind: .onkuntype, answer: "エ", choices: ["ア", "イ", "ウ", "エ"])
        let session = makeSession([jukugo, onkun])
        #expect(session.choices == ["ア", "イ", "ウ", "エ", "オ"])
        session.choose("ウ")
        session.next()
        #expect(session.choices == ["ア", "イ", "ウ", "エ"])
    }

    // MARK: - 誤字訂正

    private var goji: Question {
        Fixtures.question(
            id: "goji-1",
            kind: .goji,
            prompt: "カラスから{衣頼|いらい}が{届|とど}く。",
            answer: "依",
            choices: ["依", "意", "委", "位"],
            wrong: "衣"
        )
    }

    @Test("誤字訂正：字をタップする前は選択肢を選べない")
    func gojiNeedsTapFirst() {
        let session = makeSession([goji])
        session.choose("依")
        #expect(session.phase == .answering)
        #expect(session.marks.isEmpty)
    }

    @Test("誤字訂正：まちがった字をタップ → 正しい字を選ぶと正解")
    func gojiCorrectFlow() throws {
        let session = makeSession([goji])
        let units = RubyMarkup.units(goji.prompt)
        let id = try #require(session.wrongUnitID(in: units))
        let unit = try #require(units.first { $0.id == id })
        #expect(unit.base == "衣頼")
        session.tap(unit)
        #expect(session.phase == .answering)        // 選んだだけでは答えにならない
        #expect(session.pickedUnit?.id == id)
        #expect(session.tappedUnitID == nil)
        session.confirmTap()
        #expect(session.phase == .pickCorrect)
        #expect(session.tappedUnitID == id)
        session.choose("依")
        #expect(session.phase == .feedback(correct: true))
        #expect(session.marks == [true])
    }

    @Test("誤字訂正：正しい字を選びそこねると不正解")
    func gojiWrongPick() throws {
        let session = makeSession([goji])
        let units = RubyMarkup.units(goji.prompt)
        let unit = try #require(units.first { $0.base.contains("衣") })
        session.tap(unit)
        session.confirmTap()
        session.choose("意")
        #expect(session.phase == .feedback(correct: false))
    }

    @Test("誤字訂正：ちがう字で答えると不正解。決める前なら選び直せる")
    func gojiTapWrongPlace() throws {
        let log = AnswerLog()
        let session = makeSession([goji], log: log)
        let units = RubyMarkup.units(goji.prompt)
        let other = try #require(units.first { !$0.base.contains("衣") })
        let right = try #require(units.first { $0.base.contains("衣") })
        session.tap(other)
        session.tap(right)                          // 選び直し
        #expect(session.pickedUnit?.id == right.id)
        session.tap(other)
        session.confirmTap()
        #expect(session.phase == .feedback(correct: false))
        #expect(log.entries.map(\.correct) == [false])
        // もう一度タップして決めても数えない
        session.tap(other)
        session.confirmTap()
        #expect(session.marks == [false])
    }

    @Test("誤字訂正：選ばずに決めても何も起きない")
    func gojiConfirmWithoutPick() {
        let session = makeSession([goji])
        session.confirmTap()
        #expect(session.phase == .answering)
        #expect(session.marks.isEmpty)
    }

    @Test("答える前に next を呼んでも進まない（「次へ」の2回押し）")
    func nextOnlyFromFeedback() {
        let session = makeSession(three)
        session.next()
        #expect(session.index == 0)
        session.choose("かんじ")
        session.next()
        session.next()                              // 2回目は答えていないので進まない
        #expect(session.index == 1)
        #expect(session.phase == .answering)
    }

    @Test("誤字訂正以外ではタップしても何も起きない")
    func tapIgnoredForOtherKinds() throws {
        let session = makeSession(three)
        let unit = try #require(RubyMarkup.units(three[0].prompt).first)
        session.tap(unit)
        session.confirmTap()
        #expect(session.phase == .answering)
        #expect(session.tappedUnitID == nil)
        #expect(session.pickedUnit == nil)
    }

    @Test("全部の誤字訂正の問題：まちがった字を見つけて正しい字を選べば正解になる")
    func everyGojiQuestionIsSolvable() throws {
        let questions = Fixtures.bank.all.filter { $0.kind == .goji }
        #expect(!questions.isEmpty)
        for q in questions {
            let session = makeSession([q], grade: q.grade)
            let units = RubyMarkup.units(q.prompt)
            let id = try #require(session.wrongUnitID(in: units), "\(q.id)")
            let unit = try #require(units.first { $0.id == id })
            session.tap(unit)
            session.confirmTap()
            #expect(session.phase == .pickCorrect, "\(q.id)")
            session.choose(q.answer)
            #expect(session.phase == .feedback(correct: true), "\(q.id)")
        }
    }

    // MARK: - QuizConfig

    @Test("出題の名前")
    func configTitles() {
        #expect(QuizConfig(mode: .daily, grade: .g3).title == "今日の青オニ戦")
        #expect(QuizConfig(mode: .practice, grade: .g3).title == "もう10問")
        #expect(QuizConfig(mode: .weak, grade: .g3).title == "復習")
        #expect(QuizConfig(mode: .dojo(.bushu), grade: .g3).title == QuestionKind.bushu.dojoName)
    }
}
