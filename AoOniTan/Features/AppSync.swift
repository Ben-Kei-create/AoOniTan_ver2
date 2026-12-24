import Foundation

/// ウィジェットと夜の通知を、いまの記録にそろえる。
/// アプリを開いたとき・今日の青オニ戦を終えたとき・級や通知の設定を変えたときに呼ぶ。
enum AppSync {
    static func refresh(bank: QuestionBank, store: ProgressStore) {
        WidgetBridge.update(bank: bank, store: store)
        let on = store.reminderOn
        let hour = store.reminderHour
        let grade = store.grade
        let done = store.todayRecord() != nil
        Task { await Reminder.reschedule(on: on, hour: hour, grade: grade, doneToday: done) }
    }

    /// シェア用の画像（今日の記録があるときだけ）
    static func shareImage(bank: QuestionBank, store: ProgressStore, record: DailyRecord) -> Image? {
        let featured = record.featuredID.flatMap { bank.question(id: $0) }
            ?? DailyPlanner.daily(bank: bank, grade: record.grade).first
        return ShareImage.render(record: record, streak: store.currentStreak(), nickname: store.nickname, featured: featured)
    }
}

import SwiftUI
