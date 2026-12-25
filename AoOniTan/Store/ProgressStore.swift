import Foundation
import Observation

/// 1日ぶんの「青オニ戦」の記録
struct DailyRecord: Codable, Hashable {
    var day: String
    var grade: Grade
    var marks: [Bool]
    var oniLine: String
    /// シェア画像に出す例文の問題
    var featuredID: String? = nil

    var score: Int { marks.filter { $0 }.count }
}

/// 学習の記録。iCloud（キー値ストア）で複数の端末にそろえる。
struct ProgressSnapshot: Codable {
    /// 問題ごとの習熟の箱（0〜5）
    var boxes: [String: Int] = [:]
    /// 次に出す日時（1970年からの秒）
    var due: [String: Double] = [:]
    /// まちがえた回数
    var misses: [String: Int] = [:]
    var answeredTotal = 0
    var correctTotal = 0
    var streak = 0
    var bestStreak = 0
    var lastDailyDay: String?
    var history: [String: DailyRecord] = [:]
    var updatedAt: Double = 0
    /// お守りの数（nil は初期の1つ）。1日休んでも青い炎を守る。7日続くと1つもらえる（持てるのは1つ）。
    var charmsHeld: Int?
    /// お守りが炎を守った日
    var charmUsedOn: String?
    /// お守りをもらった日
    var charmEarnedOn: String?
}

@Observable
final class ProgressStore {
    private(set) var snap: ProgressSnapshot

    var grade: Grade {
        didSet { defaults.set(grade.rawValue, forKey: Keys.grade) }
    }
    var nickname: String {
        didSet { defaults.set(nickname, forKey: Keys.nickname) }
    }
    var showRuby: Bool {
        didSet { defaults.set(showRuby, forKey: Keys.ruby) }
    }
    var showEnglish: Bool {
        didSet { defaults.set(showEnglish, forKey: Keys.english) }
    }
    /// 夜の通知
    var reminderOn: Bool {
        didSet { defaults.set(reminderOn, forKey: Keys.reminder) }
    }
    /// 通知の時刻（時）
    var reminderHour: Int {
        didSet { defaults.set(reminderHour, forKey: Keys.reminderHour) }
    }

    /// 今日の日付。日付が変わったら更新して、ホームの「今日」の表示を作り直させる
    private(set) var dayKey = DayKey.string(for: Date())

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud = NSUbiquitousKeyValueStore.default
    @ObservationIgnored private var observer: NSObjectProtocol?
    @ObservationIgnored private var dayObserver: NSObjectProtocol?

    private enum Keys {
        static let snapshot = "ao.progress.v1"
        static let grade = "ao.grade"
        static let nickname = "ao.nickname"
        static let ruby = "ao.showRuby"
        static let english = "ao.showEnglish"
        static let reminder = "ao.reminderOn"
        static let reminderHour = "ao.reminderHour"
    }

    /// 箱ごとの次の出題までの日数
    static let intervals: [Double] = [0, 1, 2, 4, 8, 16]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.grade = Grade(rawValue: defaults.string(forKey: Keys.grade) ?? "") ?? .g3
        self.nickname = defaults.string(forKey: Keys.nickname) ?? ""
        self.showRuby = defaults.object(forKey: Keys.ruby) as? Bool ?? true
        self.showEnglish = defaults.object(forKey: Keys.english) as? Bool ?? true
        self.reminderOn = defaults.object(forKey: Keys.reminder) as? Bool ?? false
        self.reminderHour = defaults.object(forKey: Keys.reminderHour) as? Int ?? 20

        var local = ProgressSnapshot()
        if let data = defaults.data(forKey: Keys.snapshot),
           let decoded = try? JSONDecoder().decode(ProgressSnapshot.self, from: data) {
            local = decoded
        }
        self.snap = local

        cloud.synchronize()
        pullCloud()
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.pullCloud() }
        }
        dayObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshDay() }
        }
    }

    /// 日付が変わっていたら dayKey を進める（アプリを開いたまま0時をまたいだときなど）
    func refreshDay(now: Date = Date()) {
        let key = DayKey.string(for: now)
        if key != dayKey { dayKey = key }
    }

    // MARK: - 記録

    func record(_ question: Question, correct: Bool, now: Date = Date()) {
        let id = question.id
        var box = snap.boxes[id] ?? 0
        if correct {
            box = min(box + 1, 5)
            snap.correctTotal += 1
            snap.due[id] = now.addingTimeInterval(Self.intervals[box] * 86_400).timeIntervalSince1970
        } else {
            box = 0
            snap.misses[id, default: 0] += 1
            snap.due[id] = now.addingTimeInterval(10 * 60).timeIntervalSince1970
        }
        snap.boxes[id] = box
        snap.answeredTotal += 1
        save()
    }

    /// 今日の青オニ戦を終えたとき。連続日数を進める。
    func finishDaily(grade: Grade, marks: [Bool], oniLine: String, featuredID: String? = nil, now: Date = Date()) {
        let today = DayKey.string(for: now)
        if snap.lastDailyDay != today {
            if snap.lastDailyDay == DayKey.string(for: now.addingTimeInterval(-86_400)) {
                snap.streak += 1
            } else if canCharmSave(now: now) {
                // 1日休んだが、お守りが炎を守る
                snap.charmsHeld = charms - 1
                snap.charmUsedOn = today
                snap.streak += 1
            } else {
                snap.streak = 1
            }
            if snap.streak % Self.charmEvery == 0 && charms < Self.charmMax {
                snap.charmsHeld = charms + 1
                snap.charmEarnedOn = today
            }
            snap.bestStreak = max(snap.bestStreak, snap.streak)
            snap.lastDailyDay = today
        }
        snap.history[today] = DailyRecord(day: today, grade: grade, marks: marks, oniLine: oniLine, featuredID: featuredID)
        save()
    }

    func todayRecord(now: Date = Date()) -> DailyRecord? {
        _ = dayKey   // 日付が変わったら表示を作り直すため
        return snap.history[DayKey.string(for: now)]
    }

    /// 昨日やっていなければ 0 として見せる（お守りで守れるときは続いている）
    func currentStreak(now: Date = Date()) -> Int {
        _ = dayKey
        guard let last = snap.lastDailyDay else { return 0 }
        let today = DayKey.string(for: now)
        let yesterday = DayKey.string(for: now.addingTimeInterval(-86_400))
        if last == today || last == yesterday { return snap.streak }
        return canCharmSave(now: now) ? snap.streak : 0
    }

    // MARK: - お守り

    static let charmEvery = 7
    static let charmMax = 1

    var charms: Int { snap.charmsHeld ?? 1 }

    /// 昨日だけ休んでいて、お守りを持っているとき
    func canCharmSave(now: Date = Date()) -> Bool {
        _ = dayKey
        guard charms > 0, snap.streak > 0, let last = snap.lastDailyDay else { return false }
        return last == DayKey.string(for: now.addingTimeInterval(-2 * 86_400))
    }

    func charmUsedToday(now: Date = Date()) -> Bool { snap.charmUsedOn == DayKey.string(for: now) }
    func charmEarnedToday(now: Date = Date()) -> Bool { snap.charmEarnedOn == DayKey.string(for: now) }

    func box(of id: String) -> Int { snap.boxes[id] ?? 0 }
    func isSeen(_ id: String) -> Bool { snap.boxes[id] != nil }
    func misses(of id: String) -> Int { snap.misses[id] ?? 0 }

    func isDue(_ id: String, now: Date = Date()) -> Bool {
        guard let due = snap.due[id] else { return false }
        return due <= now.timeIntervalSince1970
    }

    /// 箱3以上を「定着した」とした割合
    func mastery(of questions: [Question]) -> Double {
        guard !questions.isEmpty else { return 0 }
        let learned = questions.filter { box(of: $0.id) >= 3 }.count
        return Double(learned) / Double(questions.count)
    }

    func resetAll() {
        snap = ProgressSnapshot()
        save()
    }

    // MARK: - 保存と iCloud

    private func save() {
        snap.updatedAt = Date().timeIntervalSince1970
        guard let data = try? JSONEncoder().encode(snap) else { return }
        defaults.set(data, forKey: Keys.snapshot)
        // キー値ストアは1キー1MBまで。記録はこれより十分小さい。
        cloud.set(data, forKey: Keys.snapshot)
    }

    /// 他の端末の記録のほうが新しければ取りこむ
    private func pullCloud() {
        guard let data = cloud.data(forKey: Keys.snapshot),
              let remote = try? JSONDecoder().decode(ProgressSnapshot.self, from: data),
              remote.updatedAt > snap.updatedAt else { return }
        snap = remote
        if let local = try? JSONEncoder().encode(remote) {
            defaults.set(local, forKey: Keys.snapshot)
        }
    }
}

enum DayKey {
    static func string(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// 12/24 のような短い表示
    static func short(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.month, .day], from: date)
        return "\(c.month ?? 0)/\(c.day ?? 0)"
    }
}
