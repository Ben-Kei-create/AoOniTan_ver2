import Foundation

/// 1問分のデータ。prompt はルビ記法（{漢字|かんじ}）と出題箇所（[[ ]]）を含む。
struct Question: Codable, Identifiable, Hashable {
    let id: String
    let grade: Grade
    let kind: QuestionKind
    /// 問題文（日本語、ルビ記法つき）
    let prompt: String
    let answer: String
    let choices: [String]
    /// 妙にオシャレな英語の例文
    let en: String
    /// 解説
    let note: String
    /// 誤字訂正のときの「まちがった字」
    let wrong: String?
    /// 公的資料と照合済みか（未照合は false）
    let verified: Bool
    /// 対義語・類義語：もとの熟語（例：概略）
    let given: String?
    /// 対義語・類義語：「反対」か「同じ」
    let relation: String?
    /// 問題の中心になる漢字（部首の問題では、文と分けて大きく出す）
    let kanji: String?

    /// 問題の上に出す指示
    var instruction: String {
        if grade.isKids { return kidInstruction }
        if kind == .taigi, let given {
            let rel = relation == "同じ" ? "類義語" : "対義語"
            if answer.count == 1 { return "「\(given)」の\(rel)になるよう、□に入る漢字は？" }
            return "「\(given)」の\(rel)は？"
        }
        if kind == .yoji, !prompt.contains("□") {
            return "四字熟語のカタカナを漢字に直すと？"
        }
        return kind.instruction
    }

    /// 小学生向けの級（10〜8級）の指示。漢字を少なくする。
    private var kidInstruction: String {
        if kind == .taigi, let given {
            let rel = relation == "同じ" ? "にた いみ" : "はんたいの いみ"
            if answer.count == 1 { return "「\(given)」と \(rel)に なるように、□に 入る かん字は？" }
            return "「\(given)」と \(rel)の ことばは？"
        }
        return kind.kidInstruction
    }

    /// 選択肢の表示文字
    func label(for choice: String) -> String {
        switch kind {
        case .jukugo: return JukugoType.label(for: choice)
        case .onkuntype: return OnkunType.label(for: choice)
        default: return choice
        }
    }
}

struct QuestionFile: Codable {
    let version: Int
    let generatedAt: String
    let questions: [Question]
}
