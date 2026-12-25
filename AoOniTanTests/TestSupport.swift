import Foundation
import Testing
@testable import AoOniTan

/// テストで共有する道具。アプリ側の型はすべて MainActor（SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor）なので、ここも MainActor にそろえる。
@MainActor
enum Fixtures {
    /// アプリの bundle（QuestionBank が入っている bundle）。
    /// Host Application つきのテストでは Bundle.main もアプリなので、見つからなければそちらを使う。
    static var appBundle: Bundle {
        let candidate = Bundle(for: QuestionBank.self)
        if candidate.url(forResource: "questions", withExtension: "json") != nil
            || candidate.url(forResource: "questions", withExtension: "json", subdirectory: "Resources") != nil {
            return candidate
        }
        return .main
    }

    /// 同梱の questions.json を1回だけ読む（2,300問あるので使い回す）
    static let bank = QuestionBank(bundle: appBundle)

    /// Calendar.current の正午の日付（DayKey と同じカレンダーで作る。正午なので時差・夏時間でも日がずれない）
    static func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        var c = DateComponents()
        c.year = year
        c.month = month
        c.day = day
        c.hour = hour
        return Calendar.current.date(from: c)!
    }

    /// base から n 日あと（同じ時刻）
    static func adding(days n: Int, to base: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: n, to: base)!
    }

    /// テスト用の1問。Question は let の Optional を持つので、メンバーごとのイニシャライザは全引数が必要。
    static func question(
        id: String = "test-001",
        grade: Grade = .g3,
        kind: QuestionKind = .yomi,
        prompt: String = "{青|あお}オニが[[漢字]]を{読|よ}む。",
        answer: String = "かんじ",
        choices: [String] = ["かんじ", "かんし", "がんじ", "かじ"],
        wrong: String? = nil,
        given: String? = nil,
        relation: String? = nil,
        kanji: String? = nil
    ) -> Question {
        Question(
            id: id,
            grade: grade,
            kind: kind,
            prompt: prompt,
            answer: answer,
            choices: choices,
            en: "An oddly elegant sentence.",
            note: "テスト用",
            wrong: wrong,
            verified: false,
            given: given,
            relation: relation,
            kanji: kanji
        )
    }
}

/// ProgressStore をテスト専用の UserDefaults で作り、終わったら消す。
///
/// ProgressStore は init と save() で NSUbiquitousKeyValueStore.default（iCloud のキー値ストア）も読み書きする。
/// そのままだと、前のテストやシミュレーターに残った記録を init で取りこんでしまい、結果がぶれる。
/// そこで、キー "ao.progress.v1"（ProgressStore.Keys.snapshot と同じ文字列。private なので写している）を
/// 先に退避して空にし、終わったら元に戻す。
@MainActor
func withIsolatedStore(_ body: (ProgressStore) throws -> Void) throws {
    let suiteName = "AoOniTanTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    let cloud = NSUbiquitousKeyValueStore.default
    let snapshotKey = "ao.progress.v1"
    let backup = cloud.data(forKey: snapshotKey)
    cloud.removeObject(forKey: snapshotKey)
    defer {
        if let backup {
            cloud.set(backup, forKey: snapshotKey)
        } else {
            cloud.removeObject(forKey: snapshotKey)
        }
        defaults.removePersistentDomain(forName: suiteName)
    }
    let store = ProgressStore(defaults: defaults)
    try body(store)
}
