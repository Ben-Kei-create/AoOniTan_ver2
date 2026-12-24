import Foundation
import Observation

/// 同梱の questions.json を読む
@Observable
final class QuestionBank {
    private(set) var all: [Question] = []
    private(set) var loadError: String?

    init(bundle: Bundle = .main) {
        // フォルダごと同期する形式では、Resources の中身が直下に入る。念のため両方さがす。
        guard let url = bundle.url(forResource: "questions", withExtension: "json")
                ?? bundle.url(forResource: "questions", withExtension: "json", subdirectory: "Resources") else {
            loadError = "questions.json が見つかりません"
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(QuestionFile.self, from: data)
            all = file.questions
        } catch {
            loadError = "問題データを読めませんでした: \(error.localizedDescription)"
        }
    }

    func questions(grade: Grade, kind: QuestionKind? = nil) -> [Question] {
        all.filter { $0.grade == grade && (kind == nil || $0.kind == kind) }
    }

    func question(id: String) -> Question? {
        all.first { $0.id == id }
    }

    func kinds(in grade: Grade) -> [QuestionKind] {
        let present = Set(questions(grade: grade).map(\.kind))
        return QuestionKind.allCases.filter { present.contains($0) }
    }
}
