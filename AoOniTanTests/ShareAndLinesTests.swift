import Foundation
import Testing
@testable import AoOniTan

@MainActor
@Suite("青オニのセリフ（OniLines）")
struct OniLinesTests {

    @Test("全10級に、正解・不正解のセリフが5つずつあり、空のセリフはない")
    func everyGradeHasLines() {
        for grade in Grade.allCases {
            let hit = OniLines.hit(grade)
            let miss = OniLines.miss(grade)
            #expect(hit.count == 5, "\(grade.title)")
            #expect(miss.count == 5, "\(grade.title)")
            #expect(!hit.contains { $0.isEmpty })
            #expect(!miss.contains { $0.isEmpty })
            #expect(Set(hit).isDisjoint(with: miss), "\(grade.title) で正解と不正解のセリフが同じ")
        }
    }

    @Test("キャラが同じ級は同じセリフ（10〜8級、7〜3級）")
    func personaGroups() {
        #expect(OniLines.hit(.g10) == OniLines.hit(.g8))
        #expect(OniLines.hit(.g7) == OniLines.hit(.g3))
        #expect(OniLines.hit(.g3) != OniLines.hit(.p2))
        #expect(OniLines.hit(.p2) != OniLines.hit(.g2))
    }

    @Test("最後のセリフは点数の段階で変わる")
    func finalLinesByRatio() {
        let perfect = OniLines.final(.g3, score: 10, total: 10)
        let good = OniLines.final(.g3, score: 8, total: 10)
        let half = OniLines.final(.g3, score: 5, total: 10)
        let low = OniLines.final(.g3, score: 2, total: 10)
        #expect(Set([perfect, good, half, low].map { $0.joined() }).count == 4)
        #expect(OniLines.final(.g3, score: 7, total: 10) == good)   // 0.7 ちょうどは「なかなか」
        #expect(OniLines.final(.g3, score: 4, total: 10) == half)   // 0.4 ちょうどは「五分五分」
        #expect(OniLines.final(.g3, score: 0, total: 0) == low)     // 0問のときも落ちない
        for lines in [perfect, good, half, low] {
            #expect(!lines.isEmpty)
        }
    }

    @Test("pick は種から決まったセリフを返し、マイナスの種や空のリストでも落ちない")
    func pick() {
        let lines = ["a", "b", "c"]
        #expect(OniLines.pick(lines, seed: 0) == "a")
        #expect(OniLines.pick(lines, seed: 4) == "b")
        #expect(OniLines.pick(lines, seed: -2) == "c")
        #expect(OniLines.pick([], seed: 3) == "")
    }
}

@MainActor
@Suite("なかまに送る結果（ShareCard）")
struct ShareCardTests {

    private var date: Date { Fixtures.day(2026, 12, 25) }

    @Test("結果の文字列：見出し・マス・連続日数・セリフ・名前。答えは入れない")
    func textFormat() {
        let record = DailyRecord(day: "2026-12-25", grade: .p2, marks: [true, false, true], oniLine: "いやそっちかーい！")
        let text = ShareCard.text(record: record, streak: 4, nickname: " あおい ", date: date)
        let lines = text.components(separatedBy: "\n")
        #expect(lines == [
            "AoOniTan 12/25 準2級 2/3",
            "🟦⬜️🟦",
            "青い炎 4日連続",
            "青オニ「いやそっちかーい！」",
            "— あおい",
        ])
    }

    @Test("連続1日と名前なしなら、その行は出さない")
    func omitsOptionalLines() {
        let record = DailyRecord(day: "2026-12-25", grade: .g3, marks: [true], oniLine: "正解")
        let text = ShareCard.text(record: record, streak: 1, nickname: "   ", date: date)
        #expect(text.components(separatedBy: "\n") == ["AoOniTan 12/25 3級 1/1", "🟦", "青オニ「正解」"])
    }

    @Test("送った文字列を、なかま側でそのまま読み取れる")
    func roundTrip() throws {
        let record = DailyRecord(day: "2026-12-25", grade: .g2, marks: [true, true, false, true], oniLine: "正解。まあ、大人ならこのくらいはね")
        let text = ShareCard.text(record: record, streak: 12, nickname: "あおい", date: date)
        let entries = ShareCard.parse(text)
        #expect(entries.count == 1)
        let entry = try #require(entries.first)
        #expect(entry.day == "12/25")
        #expect(entry.gradeTitle == "2級")
        #expect(entry.score == 3)
        #expect(entry.total == 4)
        #expect(entry.name == "あおい")
        #expect(entry.streak == 12)
    }

    @Test("何人ぶんまとめて貼っても読める。名前がなければ「なかま」")
    func parsesSeveralEntries() {
        let a = ShareCard.text(record: DailyRecord(day: "", grade: .g3, marks: [true, true], oniLine: "x"),
                               streak: 1, nickname: "", date: date)
        let b = ShareCard.text(record: DailyRecord(day: "", grade: .p2, marks: [false, true], oniLine: "y"),
                               streak: 3, nickname: "みどり", date: date)
        let entries = ShareCard.parse("よろしく！\n" + a + "\n\n" + b + "\n")
        #expect(entries.map(\.name) == ["なかま", "みどり"])
        #expect(entries.map(\.gradeTitle) == ["3級", "準2級"])
        #expect(entries.map(\.score) == [2, 1])
        #expect(entries.map(\.streak) == [0, 3])
    }

    @Test("関係ない文字列や、点数の読めない見出しは無視する")
    func ignoresGarbage() {
        #expect(ShareCard.parse("").isEmpty)
        #expect(ShareCard.parse("こんにちは\n— だれか\n青い炎 3日連続").isEmpty)
        #expect(ShareCard.parse("AoOniTan 12/25 3級 ばつ").isEmpty)
        #expect(ShareCard.parse("AoOniTan 12/25").isEmpty)
    }

    @Test("FriendEntry の id は日付・名前・級から作る")
    func friendEntryID() {
        let entry = FriendEntry(day: "12/25", gradeTitle: "3級", score: 8, total: 10, name: "あおい", streak: 2)
        #expect(entry.id == "12/25-あおい-3級")
    }
}
