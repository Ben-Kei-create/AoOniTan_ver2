import Foundation
import Testing
@testable import AoOniTan

@MainActor
@Suite("級（Grade）")
struct GradeTests {

    @Test("並び順は易しい順：10級 → 2級")
    func order() {
        #expect(Grade.allCases == [.g10, .g9, .g8, .g7, .g6, .g5, .g4, .g3, .p2, .g2])
        #expect(Grade.allCases.map(\.title) == ["10級", "9級", "8級", "7級", "6級", "5級", "4級", "3級", "準2級", "2級"])
    }

    @Test("全 case に名前・程度・キャラがあり、名前は重ならない")
    func textsAreFilled() {
        for grade in Grade.allCases {
            #expect(!grade.title.isEmpty)
            #expect(!grade.levelNote.isEmpty)
            #expect(!grade.oniPersona.isEmpty)
            #expect(grade.id == grade.rawValue)
        }
        #expect(Set(Grade.allCases.map(\.title)).count == Grade.allCases.count)
        #expect(Set(Grade.allCases.map(\.levelNote)).count == Grade.allCases.count)
    }

    @Test("小学生向けは10〜8級だけ")
    func kidsGrades() {
        #expect(Grade.allCases.filter(\.isKids) == [.g10, .g9, .g8])
    }

    @Test("JSON の値（\"p2\" など）から読める")
    func rawValues() {
        #expect(Grade(rawValue: "p2") == .p2)
        #expect(Grade(rawValue: "10") == .g10)
        #expect(Grade(rawValue: "2") == .g2)
        #expect(Grade(rawValue: "準2") == nil)
    }
}

@MainActor
@Suite("出題の形（QuestionKind）")
struct QuestionKindTests {

    @Test("全14の形に、大問名・道場名・指示・アイコンがある")
    func textsAreFilled() {
        #expect(QuestionKind.allCases.count == 14)
        for kind in QuestionKind.allCases {
            #expect(!kind.title.isEmpty, "\(kind.rawValue)")
            #expect(!kind.dojoName.isEmpty, "\(kind.rawValue)")
            #expect(!kind.instruction.isEmpty, "\(kind.rawValue)")
            #expect(!kind.symbol.isEmpty, "\(kind.rawValue)")
            #expect(kind.id == kind.rawValue)
        }
    }

    @Test("大問名と道場名は重ならない")
    func namesAreUnique() {
        let all = QuestionKind.allCases
        #expect(Set(all.map(\.title)).count == all.count)
        #expect(Set(all.map(\.dojoName)).count == all.count)
    }

    @Test("選択肢をシャッフルしないのは熟語の構成と音と訓だけ")
    func keepsChoiceOrder() {
        #expect(QuestionKind.allCases.filter(\.keepsChoiceOrder) == [.jukugo, .onkuntype])
    }

    @Test("漢字を大きく出すのは部首と部首名だけ")
    func showsKanjiTile() {
        #expect(QuestionKind.allCases.filter(\.showsKanjiTile) == [.bushu, .bushumei])
    }

    @Test("熟語の構成の指示はア〜オ、音と訓はア〜エ")
    func symbolInstructions() {
        #expect(QuestionKind.jukugo.instruction.contains("ア〜オ"))
        #expect(QuestionKind.onkuntype.instruction.contains("ア〜エ"))
    }
}

@MainActor
@Suite("選択肢の表示と指示（Question）")
struct QuestionLabelTests {

    @Test("熟語の構成：ア〜オに説明がつく")
    func jukugoLabels() {
        let q = Fixtures.question(kind: .jukugo, answer: "ウ", choices: ["ア", "イ", "ウ", "エ", "オ"])
        #expect(q.label(for: "ア") == "ア\u{3000}同じような意味の字を重ねた（岩石）")
        #expect(q.label(for: "イ") == "イ\u{3000}反対・対応の意味の字を重ねた（高低）")
        #expect(q.label(for: "ウ") == "ウ\u{3000}上の字が下の字を修飾している（洋画）")
        #expect(q.label(for: "エ") == "エ\u{3000}下の字が上の字の目的語・補語（着席）")
        #expect(q.label(for: "オ") == "オ\u{3000}上の字が下の字の意味を打ち消す（非常）")
        // 記号でない文字はそのまま
        #expect(q.label(for: "カ") == "カ")
    }

    @Test("音と訓：ア〜エに説明がつく")
    func onkunTypeLabels() {
        let q = Fixtures.question(kind: .onkuntype, answer: "エ", choices: ["ア", "イ", "ウ", "エ"])
        #expect(q.label(for: "ア") == "ア\u{3000}音と音（音読み＋音読み）")
        #expect(q.label(for: "イ") == "イ\u{3000}音と訓（音読み＋訓読み）")
        #expect(q.label(for: "ウ") == "ウ\u{3000}訓と訓（訓読み＋訓読み）")
        #expect(q.label(for: "エ") == "エ\u{3000}訓と音（訓読み＋音読み）")
        #expect(q.label(for: "オ") == "オ")
    }

    @Test("ほかの形は選択肢をそのまま出す")
    func otherKindsShowChoiceAsIs() {
        for kind in QuestionKind.allCases where kind != .jukugo && kind != .onkuntype {
            let q = Fixtures.question(kind: kind)
            #expect(q.label(for: "ア") == "ア", "\(kind.rawValue)")
            #expect(q.label(for: "かんじ") == "かんじ", "\(kind.rawValue)")
        }
    }

    @Test("全部の記号に説明があり、ラベルは「記号＋全角空白＋説明」")
    func everySymbolHasExplanation() {
        for t in JukugoType.allCases {
            #expect(!t.explanation.isEmpty)
            #expect(JukugoType.label(for: t.rawValue) == t.rawValue + "\u{3000}" + t.explanation)
        }
        for t in OnkunType.allCases {
            #expect(!t.explanation.isEmpty)
            #expect(OnkunType.label(for: t.rawValue) == t.rawValue + "\u{3000}" + t.explanation)
        }
    }

    @Test("対義語・類義語の指示：□1字なら□の文、2字以上なら熟語を聞く")
    func taigiInstruction() {
        let oneChar = Fixtures.question(kind: .taigi, prompt: "[[□い]]", answer: "軽", choices: ["軽", "細", "浅", "弱"],
                                        given: "重い", relation: "反対")
        #expect(oneChar.instruction == "「重い」の対義語になるよう、□に入る漢字は？")

        let synonym = Fixtures.question(kind: .taigi, prompt: "[[□い]]", answer: "速", choices: ["速", "遅", "強", "弱"],
                                        given: "早い", relation: "同じ")
        #expect(synonym.instruction == "「早い」の類義語になるよう、□に入る漢字は？")

        let twoChars = Fixtures.question(kind: .taigi, prompt: "[[□□]]", answer: "詳細", choices: ["詳細", "細部", "要約", "全体"],
                                         given: "概略", relation: "反対")
        #expect(twoChars.instruction == "「概略」の対義語は？")

        // given がなければ形の指示
        let noGiven = Fixtures.question(kind: .taigi, answer: "軽", choices: ["軽", "細", "浅", "弱"])
        #expect(noGiven.instruction == QuestionKind.taigi.instruction)
    }

    @Test("四字熟語の指示：□があれば□の文、なければカタカナを直す文")
    func yojiInstruction() {
        let blank = Fixtures.question(kind: .yoji, prompt: "[[□口同音]]に", answer: "異", choices: ["異", "意", "以", "位"])
        #expect(blank.instruction == QuestionKind.yoji.instruction)
        let katakana = Fixtures.question(kind: .yoji, prompt: "[[イクドウオン]]に", answer: "異口同音",
                                         choices: ["異口同音", "意口同音", "異句同音", "異口同温"])
        #expect(katakana.instruction == "四字熟語のカタカナを漢字に直すと？")
    }

    @Test("そのほかの形は QuestionKind の指示をそのまま使う")
    func defaultInstruction() {
        for kind in QuestionKind.allCases where kind != .taigi && kind != .yoji {
            #expect(Fixtures.question(kind: kind).instruction == kind.instruction, "\(kind.rawValue)")
        }
    }

    @Test("10〜8級は、漢字の少ないやさしい指示になる")
    func kidInstruction() {
        let yomi = Fixtures.question(grade: .g10, kind: .yomi)
        #expect(yomi.instruction == QuestionKind.yomi.kidInstruction)
        #expect(yomi.instruction != QuestionKind.yomi.instruction)
        let taigi = Fixtures.question(grade: .g8, kind: .taigi, answer: "軽", choices: ["軽", "細", "浅", "弱"],
                                      given: "重い", relation: "反対")
        #expect(taigi.instruction == "「重い」と はんたいの いみに なるように、□に 入る かん字は？")
        // 7級からはふつうの指示
        #expect(Fixtures.question(grade: .g7, kind: .yomi).instruction == QuestionKind.yomi.instruction)
    }

    @Test("全問：指示が空でない")
    func everyQuestionHasInstruction() {
        let bad = Fixtures.bank.all.filter { $0.instruction.isEmpty }
        #expect(bad.isEmpty)
    }
}
