import Foundation
import Testing
@testable import AoOniTan

/// 同梱の questions.json（全級・全問）の点検
@MainActor
@Suite("問題データ（questions.json）")
struct QuestionDataTests {

    /// 形ごとに許す選択肢の数（形を足したら、ここも足さないとコンパイルが通らない）
    static func allowedChoiceCounts(_ kind: QuestionKind) -> ClosedRange<Int> {
        switch kind {
        case .yomi, .kaki, .okuri, .yoji, .taigi, .bushu, .goji, .onkun, .yojiimi, .bushumei:
            return 4...4
        case .doukun:
            return 4...5
        case .jukugo, .shikibetsu:
            return 5...5
        case .onkuntype:
            return 4...4
        }
    }

    /// 問題文の中の出題箇所（[[ ]]）の数
    static func expectedTargetCount(_ kind: QuestionKind) -> Int {
        switch kind {
        case .yomi, .kaki, .okuri, .doukun, .jukugo, .yoji, .taigi, .onkuntype:
            return 1
        case .onkun:
            return 2
        case .bushu, .goji, .shikibetsu, .yojiimi, .bushumei:
            return 0
        }
    }

    private var all: [Question] { Fixtures.bank.all }

    @Test("JSON をそのままデコードできる")
    func decodesRawJSON() throws {
        let bundle = Fixtures.appBundle
        let url = try #require(
            bundle.url(forResource: "questions", withExtension: "json")
                ?? bundle.url(forResource: "questions", withExtension: "json", subdirectory: "Resources"),
            "アプリの bundle に questions.json がない（Copy Bundle Resources を確認）"
        )
        let data = try Data(contentsOf: url)
        let file = try JSONDecoder().decode(QuestionFile.self, from: data)
        #expect(file.version >= 1)
        #expect(!file.generatedAt.isEmpty)
        #expect(file.questions.count >= 2000)
        #expect(file.questions.count == Fixtures.bank.all.count)
    }

    @Test("QuestionBank が読み込みエラーなしで全問を持つ")
    func bankLoads() {
        #expect(Fixtures.bank.loadError == nil)
        #expect(!all.isEmpty)
    }

    @Test("id が重複しない")
    func uniqueIDs() {
        var seen = Set<String>()
        var duplicates: [String] = []
        for q in all where !seen.insert(q.id).inserted {
            duplicates.append(q.id)
        }
        #expect(duplicates.isEmpty, "重複した id: \(duplicates.prefix(10))")
    }

    @Test("id の頭が級と合っている（g3- / p2- など）")
    func idPrefixMatchesGrade() {
        let bad = all.filter { q in
            let prefix = q.grade == .p2 ? "p2-" : "g\(q.grade.rawValue)-"
            return !q.id.hasPrefix(prefix)
        }
        #expect(bad.isEmpty, "級と合わない id: \(bad.prefix(10).map(\.id))")
    }

    @Test("全10級に問題があり、どの級も今日の10問をそろえられる")
    func everyGradeHasQuestions() {
        for grade in Grade.allCases {
            let count = Fixtures.bank.questions(grade: grade).count
            #expect(count >= DailyPlanner.size, "\(grade.title) は \(count) 問しかない")
        }
    }

    @Test("答えが選択肢に入っている")
    func answerIsAChoice() {
        let bad = all.filter { !$0.choices.contains($0.answer) }
        #expect(bad.isEmpty, "答えが選択肢にない: \(bad.prefix(10).map(\.id))")
    }

    @Test("選択肢に重複がない")
    func choicesAreUnique() {
        let bad = all.filter { Set($0.choices).count != $0.choices.count }
        #expect(bad.isEmpty, "選択肢が重複: \(bad.prefix(10).map(\.id))")
    }

    @Test("形ごとの選択肢の数")
    func choiceCountPerKind() {
        let bad = all.filter { !Self.allowedChoiceCounts($0.kind).contains($0.choices.count) }
        #expect(bad.isEmpty, "選択肢の数がおかしい: \(bad.prefix(10).map { "\($0.id)(\($0.kind.rawValue):\($0.choices.count))" })")
    }

    @Test("文字・答え・選択肢・英文・解説が空でなく、前後に空白がない")
    func noEmptyFields() {
        let bad = all.filter { q in
            q.prompt.isEmpty || q.answer.isEmpty || q.en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || q.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || q.choices.contains { $0.isEmpty || $0 != $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                || q.answer != q.answer.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        #expect(bad.isEmpty, "空や空白つきの項目: \(bad.prefix(10).map(\.id))")
    }

    @Test("ルビ記法が閉じていて、外したあとに記号が残らない")
    func markupIsWellFormed() {
        let bad = all.filter { q in
            let plain = RubyMarkup.plainText(q.prompt)
            return plain.contains("{") || plain.contains("}") || plain.contains("|")
                || plain.contains("[[") || plain.contains("]]")
        }
        #expect(bad.isEmpty, "記法が壊れている: \(bad.prefix(10).map(\.id))")
    }

    @Test("出題箇所（[[ ]]）の数が形に合っている")
    func targetCountPerKind() {
        let bad = all.filter { q in
            RubyMarkup.units(q.prompt).filter(\.isTarget).count != Self.expectedTargetCount(q.kind)
        }
        #expect(bad.isEmpty, "出題箇所の数がおかしい: \(bad.prefix(10).map { "\($0.id)(\($0.kind.rawValue))" })")
    }

    @Test("選択肢の字数がそろっていて、長さで答えがばれない形")
    func choiceLengthsMatchAnswer() {
        let kinds: Set<QuestionKind> = [.kaki, .doukun, .taigi, .jukugo, .bushu, .shikibetsu, .yoji, .goji, .yojiimi, .onkuntype]
        let bad = all.filter { q in
            kinds.contains(q.kind) && q.choices.contains { $0.count != q.answer.count }
        }
        #expect(bad.isEmpty, "選択肢の字数がばらばら: \(bad.prefix(10).map(\.id))")
    }

    @Test("熟語の構成はア〜オ、音と訓はア〜エを本番の順で持つ")
    func symbolChoices() {
        let jukugo = JukugoType.allCases.map(\.rawValue)
        let onkun = OnkunType.allCases.map(\.rawValue)
        #expect(jukugo == ["ア", "イ", "ウ", "エ", "オ"])
        #expect(onkun == ["ア", "イ", "ウ", "エ"])
        let badJukugo = all.filter { $0.kind == .jukugo && $0.choices != jukugo }
        let badOnkun = all.filter { $0.kind == .onkuntype && $0.choices != onkun }
        #expect(badJukugo.isEmpty, "熟語の構成の選択肢: \(badJukugo.prefix(10).map(\.id))")
        #expect(badOnkun.isEmpty, "音と訓の選択肢: \(badOnkun.prefix(10).map(\.id))")
    }

    @Test("誤字訂正：まちがった字があり、文の中でタップできる")
    func gojiHasWrongKanji() {
        let goji = all.filter { $0.kind == .goji }
        #expect(!goji.isEmpty)
        for q in goji {
            let wrong = q.wrong ?? ""
            #expect(!wrong.isEmpty, "\(q.id) に wrong がない")
            #expect(wrong != q.answer, "\(q.id) は wrong と答えが同じ")
            let units = RubyMarkup.units(q.prompt)
            #expect(units.contains { $0.base.contains(wrong) }, "\(q.id) の文に「\(wrong)」がない")
        }
    }

    @Test("誤字訂正以外は wrong を持たない／対義語・類義語以外は given を持たない")
    func optionalFieldsOnlyWhereUsed() {
        #expect(all.filter { $0.kind != .goji && $0.wrong != nil }.isEmpty)
        #expect(all.filter { $0.kind != .taigi && $0.given != nil }.isEmpty)
    }

    @Test("対義語・類義語：もとの熟語と「反対」「同じ」がある")
    func taigiHasGivenAndRelation() {
        let bad = all.filter { q in
            q.kind == .taigi && ((q.given ?? "").isEmpty || !["反対", "同じ"].contains(q.relation ?? ""))
        }
        #expect(bad.isEmpty, "given / relation がない: \(bad.prefix(10).map(\.id))")
    }

    @Test("部首・部首名：大きく出す漢字がある")
    func bushuHasKanji() {
        let bad = all.filter { q in
            q.kind.showsKanjiTile && (q.kanji ?? "").isEmpty
        }
        #expect(bad.isEmpty, "kanji がない: \(bad.prefix(10).map(\.id))")
    }

    @Test("□の数と答えの字数が合う（漢字識別は□3つに1字）")
    func squaresMatchAnswer() {
        for q in all where q.prompt.contains("□") {
            let squares = q.prompt.filter { $0 == "□" }.count
            switch q.kind {
            case .shikibetsu:
                #expect(squares == 3, "\(q.id) の□が3つでない")
                #expect(q.answer.count == 1, "\(q.id) の答えが1字でない")
            case .taigi, .yoji:
                #expect(squares == q.answer.count, "\(q.id) の□の数と答えの字数がちがう")
            default:
                Issue.record("\(q.id)（\(q.kind.rawValue)）に□がある")
            }
        }
        #expect(all.filter { $0.kind == .shikibetsu && !$0.prompt.contains("□") }.isEmpty)
    }

    @Test("音読みと訓読み：答えも選択肢も「・」で2つに分かれている")
    func onkunHasTwoReadings() {
        let bad = all.filter { q in
            q.kind == .onkun && ([q.answer] + q.choices).contains { reading in
                reading.filter { $0 == "・" }.count != 1
            }
        }
        #expect(bad.isEmpty, "「・」がない: \(bad.prefix(10).map(\.id))")
    }

    @Test("四字熟語の意味：答えも選択肢も4字")
    func yojiimiIsFourCharacters() {
        let bad = all.filter { q in
            q.kind == .yojiimi && q.choices.contains { $0.count != 4 }
        }
        #expect(bad.isEmpty, "4字でない: \(bad.prefix(10).map(\.id))")
    }

    @Test("QuestionBank の絞りこみと探しもの")
    func bankQueries() throws {
        let bank = Fixtures.bank
        for grade in Grade.allCases {
            let inGrade = bank.questions(grade: grade)
            #expect(inGrade.allSatisfy { $0.grade == grade })
            let kinds = bank.kinds(in: grade)
            #expect(!kinds.isEmpty)
            // kinds(in:) は QuestionKind.allCases の順
            let order = QuestionKind.allCases
            let positions = kinds.compactMap { order.firstIndex(of: $0) }
            #expect(positions == positions.sorted())
            // 形ごとに分けた数の合計が級の問題数になる
            let sum = kinds.reduce(0) { $0 + bank.questions(grade: grade, kind: $1).count }
            #expect(sum == inGrade.count)
        }
        let first = try #require(bank.all.first)
        #expect(bank.question(id: first.id) == first)
        #expect(bank.question(id: "no-such-id") == nil)
    }
}
