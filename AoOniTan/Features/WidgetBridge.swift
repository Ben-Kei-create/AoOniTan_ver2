import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// ウィジェットに渡す中身。App Group の UserDefaults に JSON で置く。
/// ウィジェット側（WidgetExtension/AoOniTanWidget.swift）にも同じ形の struct がある。
struct WidgetSnapshot: Codable {
    var day: String
    var gradeTitle: String
    var streak: Int
    var doneToday: Bool
    var score: Int?
    var kindTitle: String
    var instruction: String
    /// フリガナを外した例文。出題箇所は［ ］で囲む
    var sentence: String
}

enum WidgetBridge {
    /// Xcode の Signing & Capabilities で、アプリとウィジェットの両方にこの App Group を足す
    static let appGroup = "group.com.fumiakiMogi777.AoOniTan"
    static let key = "ao.widget.v1"

    static func update(bank: QuestionBank, store: ProgressStore, now: Date = Date()) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        let grade = store.grade
        let first = DailyPlanner.daily(bank: bank, grade: grade, date: now).first
        let record = store.todayRecord(now: now)
        let sentence: String = {
            guard let q = first else { return "" }
            var text = q.prompt
            // ルビは外し（小学生向けの級は読みにする）、出題箇所は［ ］に
            text = RubyMarkup.parse(text).map { token -> String in
                switch token {
                case .plain(let t): return t
                // 小学生向けの級は、ルビのある語を読みにして漢字を減らす
                case .ruby(let base, let reading): return grade.isKids ? reading : base
                case .target(let t): return "［\(t)］"
                }
            }.joined()
            return text
        }()
        let snapshot = WidgetSnapshot(
            day: DayKey.string(for: now),
            gradeTitle: grade.title,
            streak: store.currentStreak(now: now),
            doneToday: record != nil,
            score: record?.score,
            kindTitle: first?.kind.title ?? "",
            instruction: {
                guard let q = first else { return "" }
                if q.kind == .bushu, let k = q.kanji { return "「\(k)」の部首は？" }
                if q.kind == .bushumei, let k = q.kanji { return "「\(k)」の部首の名前は？" }
                return q.instruction
            }(),
            sentence: sentence
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: key)
        }
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
