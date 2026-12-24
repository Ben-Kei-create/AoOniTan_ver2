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

    /// 選択肢の表示文字
    func label(for choice: String) -> String {
        kind == .jukugo ? JukugoType.label(for: choice) : choice
    }
}

struct QuestionFile: Codable {
    let version: Int
    let generatedAt: String
    let questions: [Question]
}
