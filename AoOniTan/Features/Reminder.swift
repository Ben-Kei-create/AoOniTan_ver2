import Foundation
import UserNotifications

/// 夜の「今日の青オニ戦まだだぞ」通知。
/// くり返し通知にせず、この先7日ぶんを1日ずつ入れる（終わった日は入れない・毎回ちがうセリフ）。
enum Reminder {
    static let idPrefix = "ao.reminder."

    /// 許可をたずねる。許可されたら true。
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// 入れなおす。アプリを開いたとき・今日の青オニ戦を終えたとき・設定を変えたときに呼ぶ。
    static func reschedule(on: Bool, hour: Int, grade: Grade, doneToday: Bool, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(idPrefix) })
        guard on else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let calendar = Calendar.current
        for offset in 0..<7 {
            if offset == 0 && doneToday { continue }
            guard let day = calendar.date(byAdding: .day, value: offset, to: now),
                  let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  fire > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = "青オニ"
            content.body = OniLines.pick(lines(for: grade), seed: Int(StableHash.of(DayKey.string(for: day)) % 991))
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let request = UNNotificationRequest(
                identifier: idPrefix + DayKey.string(for: day),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            )
            try? await center.add(request)
        }
    }

    private static func lines(for grade: Grade) -> [String] {
        switch grade {
        case .g10, .g9, .g8: return [
            "きょうの青オニ戦、まだだよ。いっしょにやろう",
            "10もんだけ、オレとあそぼう",
            "おもしろいもんだい、よういしてまってるよ",
            "まいにちつづけてるの、すごいね。きょうも1回！",
        ]
        case .g7, .g6, .g5, .g4, .g3: return [
            "今日の青オニ戦、まだだぞ。1分で終わるって",
            "おーい、10問だけ付き合ってくれ。オレ、ひまなんだ",
            "今日の問題、けっこうおもしろいの用意したんだけどな",
            "連続記録、今日で止めるのはもったいないぞ",
        ]
        case .p2: return [
            "今日の青オニ戦まだやで。寝る前にツッコんでいき",
            "問題がスタンバってる。オレもスタンバってる",
            "1分でええねん。1分で。",
            "今日やらんかったら、明日のオレがすねるで",
        ]
        case .g2: return [
            "今日の分、まだだよね。知ってるよ",
            "大人なら10問くらい、さっと片づけるでしょ",
            "連続記録、ここで終わらせる気？",
            "寝る前の1分で、明日の自分が少し賢くなる",
        ]
        }
    }
}
