import Foundation
import Testing
@testable import AoOniTan

@MainActor
@Suite("ルビ記法（RubyMarkup）")
struct RubyMarkupTests {

    @Test("{漢字|かな} はフリガナつきのまとまりになる")
    func parsesRuby() {
        let tokens = RubyMarkup.parse("{青|あお}オニ")
        #expect(tokens == [.ruby(base: "青", reading: "あお"), .plain("オニ")])
    }

    @Test("[[ ]] は出題箇所になる")
    func parsesTarget() {
        let tokens = RubyMarkup.parse("カエルは[[一つ]]だけ")
        #expect(tokens == [.plain("カエルは"), .target("一つ"), .plain("だけ")])
    }

    @Test("ルビ・出題箇所・ふつうの文字がまざった文")
    func parsesMixed() {
        let source = "カエルは{毎朝|まいあさ}、どんぐりを[[一つ]]だけ{帽子|ぼうし}にのせる。"
        let tokens = RubyMarkup.parse(source)
        #expect(tokens == [
            .plain("カエルは"),
            .ruby(base: "毎朝", reading: "まいあさ"),
            .plain("、どんぐりを"),
            .target("一つ"),
            .plain("だけ"),
            .ruby(base: "帽子", reading: "ぼうし"),
            .plain("にのせる。"),
        ])
    }

    @Test("□ はふつうの文字として残る")
    func keepsSquares() {
        #expect(RubyMarkup.parse("□題・日□・□長") == [.plain("□題・日□・□長")])
        #expect(RubyMarkup.parse("[[□口同音]]に") == [.target("□口同音"), .plain("に")])
        let units = RubyMarkup.units("[[□い]]")
        #expect(units.count == 1)
        #expect(units.first?.base == "□い")
        #expect(units.first?.isTarget == true)
    }

    @Test("出題箇所が2つある文（音読みと訓読み）")
    func twoTargets() {
        let tokens = RubyMarkup.parse("[[繭糸]]の{長|なが}さと[[繭]]")
        #expect(tokens == [.target("繭糸"), .plain("の"), .ruby(base: "長", reading: "なが"), .plain("さと"), .target("繭")])
    }

    @Test("| のない {} や閉じていない記号は、そのまま文字として残る")
    func malformedMarkupStaysPlain() {
        #expect(RubyMarkup.parse("{青}オニ") == [.plain("{青}オニ")])
        #expect(RubyMarkup.parse("{青|あお") == [.plain("{青|あお")])
        #expect(RubyMarkup.parse("[[一つ") == [.plain("[[一つ")])
        #expect(RubyMarkup.parse("[一つ]") == [.plain("[一つ]")])
    }

    @Test("空の文字列は何も返さない")
    func emptySource() {
        #expect(RubyMarkup.parse("").isEmpty)
        #expect(RubyMarkup.units("").isEmpty)
        #expect(RubyMarkup.plainText("") == "")
    }

    @Test("units：ふつうの文字は1字ずつ、ルビと出題箇所はまとまりで、id は0からの連番")
    func unitsSplitPlainCharacters() {
        let units = RubyMarkup.units("{青|あお}オニが[[一つ]]")
        #expect(units.map(\.base) == ["青", "オ", "ニ", "が", "一つ"])
        #expect(units.map(\.reading) == ["あお", nil, nil, nil, nil])
        #expect(units.map(\.isTarget) == [false, false, false, false, true])
        #expect(units.map(\.id) == Array(0..<5))
        #expect(units == [
            RubyUnit(id: 0, base: "青", reading: "あお", isTarget: false),
            RubyUnit(id: 1, base: "オ", reading: nil, isTarget: false),
            RubyUnit(id: 2, base: "ニ", reading: nil, isTarget: false),
            RubyUnit(id: 3, base: "が", reading: nil, isTarget: false),
            RubyUnit(id: 4, base: "一つ", reading: nil, isTarget: true),
        ])
    }

    @Test("plainText はルビと記号を外す")
    func plainTextStripsMarkup() {
        let source = "{校長先生|こうちょうせんせい}は[[マルク]]なる。□"
        #expect(RubyMarkup.plainText(source) == "校長先生はマルクなる。□")
    }

    @Test("全問：units をつなぐと plainText と同じ文になる")
    func unitsMatchPlainTextForAllQuestions() {
        let bad = Fixtures.bank.all.filter { q in
            RubyMarkup.units(q.prompt).map(\.base).joined() != RubyMarkup.plainText(q.prompt)
        }
        #expect(bad.isEmpty, "units と plainText がちがう: \(bad.prefix(10).map(\.id))")
    }
}
