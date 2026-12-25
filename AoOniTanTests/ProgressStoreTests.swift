import Foundation
import Testing
@testable import AoOniTan

/// 学習の記録・連続日数・お守り。
/// どのテストも withIsolatedStore（テスト専用の UserDefaults、iCloud のキーは退避して戻す）の中で動かす。
@MainActor
@Suite("学習の記録（ProgressStore）", .serialized)
struct ProgressStoreTests {

    /// 2026-12-01 正午を1日目とした n 日目
    private func day(_ n: Int) -> Date {
        Fixtures.adding(days: n - 1, to: Fixtures.day(2026, 12, 1))
    }

    /// n 日目の青オニ戦を終える
    private func play(_ store: ProgressStore, day n: Int) {
        store.finishDaily(grade: .g3, marks: [true, false, true], oniLine: "テスト", now: day(n))
    }

    // MARK: - 初期値と保存

    @Test("初めての起動：3級・フリガナあり・英文あり・通知なし（20時）・記録なし・お守り1つ")
    func defaultsOnFirstLaunch() throws {
        try withIsolatedStore { store in
            #expect(store.grade == .g3)
            #expect(store.nickname == "")
            #expect(store.showRuby == true)
            #expect(store.showEnglish == true)
            #expect(store.reminderOn == false)
            #expect(store.reminderHour == 20)
            #expect(store.snap.streak == 0)
            #expect(store.snap.lastDailyDay == nil)
            #expect(store.currentStreak(now: day(1)) == 0)
            #expect(store.charms == 1)
            #expect(store.todayRecord(now: day(1)) == nil)
        }
    }

    @Test("設定と記録は同じ UserDefaults から読み直せる")
    func persistsToDefaults() throws {
        let suiteName = "AoOniTanTests.persist.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        try withIsolatedStore { _ in
            // withIsolatedStore で iCloud のキーを退避したうえで、同じ defaults を2回読む
            let first = ProgressStore(defaults: defaults)
            first.grade = .p2
            first.nickname = "あおい"
            first.showRuby = false
            first.reminderHour = 21
            let q = try #require(Fixtures.bank.questions(grade: .p2).first)
            first.record(q, correct: true, now: day(1))

            let second = ProgressStore(defaults: defaults)
            #expect(second.grade == .p2)
            #expect(second.nickname == "あおい")
            #expect(second.showRuby == false)
            #expect(second.reminderHour == 21)
            #expect(second.box(of: q.id) == 1)
            #expect(second.snap.answeredTotal == 1)
        }
    }

    // MARK: - 1問ごとの記録

    @Test("正解で箱が1つ上がり、箱の日数あとに出題の時期が来る（箱は5まで）")
    func recordCorrect() throws {
        try withIsolatedStore { store in
            let q = Fixtures.question(id: "t-correct")
            #expect(!store.isSeen(q.id))
            store.record(q, correct: true, now: day(1))
            #expect(store.isSeen(q.id))
            #expect(store.box(of: q.id) == 1)
            #expect(store.snap.correctTotal == 1)
            #expect(store.snap.answeredTotal == 1)
            // 箱1は1日後
            #expect(!store.isDue(q.id, now: day(1)))
            #expect(store.isDue(q.id, now: day(1).addingTimeInterval(86_400)))

            for _ in 0..<10 { store.record(q, correct: true, now: day(1)) }
            #expect(store.box(of: q.id) == 5)
            #expect(ProgressStore.intervals.count == 6)
        }
    }

    @Test("まちがえると箱0にもどり、まちがえた回数が増え、10分後にまた出る")
    func recordMiss() throws {
        try withIsolatedStore { store in
            let q = Fixtures.question(id: "t-miss")
            store.record(q, correct: true, now: day(1))
            store.record(q, correct: true, now: day(1))
            store.record(q, correct: false, now: day(1))
            #expect(store.box(of: q.id) == 0)
            #expect(store.misses(of: q.id) == 1)
            #expect(store.snap.answeredTotal == 3)
            #expect(store.snap.correctTotal == 2)
            #expect(!store.isDue(q.id, now: day(1).addingTimeInterval(9 * 60)))
            #expect(store.isDue(q.id, now: day(1).addingTimeInterval(10 * 60)))
            #expect(!store.isDue("never-answered", now: day(1)))
        }
    }

    @Test("定着度：箱3以上の割合")
    func mastery() throws {
        try withIsolatedStore { store in
            let a = Fixtures.question(id: "m-a")
            let b = Fixtures.question(id: "m-b")
            #expect(store.mastery(of: []) == 0)
            #expect(store.mastery(of: [a, b]) == 0)
            for _ in 0..<3 { store.record(a, correct: true, now: day(1)) }
            #expect(store.mastery(of: [a, b]) == 0.5)
        }
    }

    @Test("リセットで記録が消える")
    func resetAll() throws {
        try withIsolatedStore { store in
            let q = Fixtures.question(id: "r-1")
            store.record(q, correct: false, now: day(1))
            play(store, day: 1)
            store.resetAll()
            #expect(!store.isSeen(q.id))
            #expect(store.snap.streak == 0)
            #expect(store.snap.history.isEmpty)
            #expect(store.charms == 1)
        }
    }

    // MARK: - 連続日数

    @Test("毎日やると連続日数が1ずつ増え、今日の記録が残る")
    func streakCountsConsecutiveDays() throws {
        try withIsolatedStore { store in
            for n in 1...5 { play(store, day: n) }
            #expect(store.snap.streak == 5)
            #expect(store.snap.bestStreak == 5)
            #expect(store.currentStreak(now: day(5)) == 5)
            let record = try #require(store.todayRecord(now: day(5)))
            #expect(record.day == DayKey.string(for: day(5)))
            #expect(record.grade == .g3)
            #expect(record.score == 2)
            #expect(store.snap.history.count == 5)
        }
    }

    @Test("同じ日に2回終えても連続日数は増えず、記録は上書き")
    func sameDayTwice() throws {
        try withIsolatedStore { store in
            play(store, day: 1)
            store.finishDaily(grade: .p2, marks: [true, true], oniLine: "2回目", now: day(1).addingTimeInterval(3600))
            #expect(store.snap.streak == 1)
            #expect(store.todayRecord(now: day(1))?.grade == .p2)
            #expect(store.todayRecord(now: day(1))?.score == 2)
            #expect(store.snap.history.count == 1)
        }
    }

    @Test("昨日やっていれば今日まだでも続いて見える。2日あくと（お守りなしなら）0")
    func currentStreakDisplay() throws {
        try withIsolatedStore { store in
            for n in 1...3 { play(store, day: n) }
            #expect(store.currentStreak(now: day(3)) == 3)
            #expect(store.currentStreak(now: day(4)) == 3)   // 昨日やった
            #expect(store.currentStreak(now: day(5)) == 3)   // 1日休み、お守りで守れる
            #expect(store.currentStreak(now: day(6)) == 0)   // 2日休み
        }
    }

    // MARK: - お守り

    @Test("1日休んでも、お守りが炎を守る（お守りは減る）")
    func charmSavesOneMissedDay() throws {
        try withIsolatedStore { store in
            for n in 1...3 { play(store, day: n) }
            #expect(store.charms == 1)
            #expect(store.canCharmSave(now: day(5)))
            play(store, day: 5)            // 4日目を休んだ
            #expect(store.snap.streak == 4)
            #expect(store.charms == 0)
            #expect(store.charmUsedToday(now: day(5)))
            #expect(!store.charmUsedToday(now: day(6)))
        }
    }

    @Test("2日休むと、お守りがあっても切れる（お守りは減らない）")
    func twoMissedDaysBreakStreak() throws {
        try withIsolatedStore { store in
            for n in 1...3 { play(store, day: n) }
            #expect(!store.canCharmSave(now: day(6)))
            play(store, day: 6)            // 4・5日目を休んだ
            #expect(store.snap.streak == 1)
            #expect(store.snap.bestStreak == 3)
            #expect(store.charms == 1)
            #expect(!store.charmUsedToday(now: day(6)))
        }
    }

    @Test("お守りがないときに1日休むと切れる")
    func missWithoutCharmBreaksStreak() throws {
        try withIsolatedStore { store in
            for n in 1...3 { play(store, day: n) }
            play(store, day: 5)            // お守りを使う（連続4）
            #expect(store.charms == 0)
            #expect(store.currentStreak(now: day(7)) == 0)
            #expect(!store.canCharmSave(now: day(7)))
            play(store, day: 7)            // 6日目を休んだが、お守りがない
            #expect(store.snap.streak == 1)
            #expect(store.snap.bestStreak == 4)
        }
    }

    @Test("7日続くごとにお守りを1つもらえる（持てるのは1つまで）")
    func earnsCharmEverySevenDays() throws {
        try withIsolatedStore { store in
            #expect(ProgressStore.charmEvery == 7)
            #expect(ProgressStore.charmMax == 1)

            // 初めから1つ持っているので、7日目には増えない（上限1）
            for n in 1...7 { play(store, day: n) }
            #expect(store.snap.streak == 7)
            #expect(store.charms == 1)
            #expect(!store.charmEarnedToday(now: day(7)))

            // 9日目を休んでお守りを使う → 連続8、お守り0
            play(store, day: 8)
            play(store, day: 10)
            #expect(store.snap.streak == 9)
            #expect(store.charms == 0)

            // 連続14（15日目）でお守りをもらう
            for n in 11...15 { play(store, day: n) }
            #expect(store.snap.streak == 14)
            #expect(store.charms == 1)
            #expect(store.charmEarnedToday(now: day(15)))
            #expect(!store.charmEarnedToday(now: day(16)))

            // 連続21になっても1つのまま
            for n in 16...22 { play(store, day: n) }
            #expect(store.snap.streak == 21)
            #expect(store.charms == 1)
        }
    }

    @Test("使ったお守りは、もらうまで次の1日休みを守れない")
    func charmIsSingleUse() throws {
        try withIsolatedStore { store in
            for n in 1...2 { play(store, day: n) }
            play(store, day: 4)            // お守りで守る（連続3）
            #expect(store.snap.streak == 3)
            play(store, day: 6)            // もうお守りがない
            #expect(store.snap.streak == 1)
        }
    }

    @Test("まだ一度もやっていなければ、お守りで守るものはない")
    func noCharmSaveBeforeFirstPlay() throws {
        try withIsolatedStore { store in
            #expect(!store.canCharmSave(now: day(3)))
            play(store, day: 3)
            #expect(store.snap.streak == 1)
            #expect(store.charms == 1)
        }
    }
}

@MainActor
@Suite("日付のキー（DayKey）と1日の記録（DailyRecord）")
struct DayKeyTests {

    @Test("DayKey は yyyy-MM-dd、short は M/d")
    func formats() {
        let date = Fixtures.day(2026, 1, 5)
        #expect(DayKey.string(for: date) == "2026-01-05")
        #expect(DayKey.short(for: date) == "1/5")
        #expect(DayKey.string(for: Fixtures.day(2026, 12, 25)) == "2026-12-25")
        #expect(DayKey.short(for: Fixtures.day(2026, 12, 25)) == "12/25")
    }

    @Test("同じ日なら時刻が違っても同じキー")
    func sameDaySameKey() {
        let morning = Fixtures.day(2026, 12, 25, hour: 0)
        let night = Fixtures.day(2026, 12, 25, hour: 23)
        #expect(DayKey.string(for: morning) == DayKey.string(for: night))
    }

    @Test("DailyRecord.score は正解の数")
    func dailyRecordScore() {
        let record = DailyRecord(day: "2026-12-25", grade: .g2, marks: [true, false, true, true], oniLine: "")
        #expect(record.score == 3)
        #expect(record.featuredID == nil)
        #expect(DailyRecord(day: "x", grade: .g2, marks: [], oniLine: "").score == 0)
    }

    @Test("お守りの項目がない古い記録も読める（charmsHeld が nil ならお守り1つ）")
    func decodesOldSnapshot() throws {
        let old = ProgressSnapshot(streak: 3, bestStreak: 5, lastDailyDay: "2026-12-24")
        let data = try JSONEncoder().encode(old)
        let decoded = try JSONDecoder().decode(ProgressSnapshot.self, from: data)
        #expect(decoded.streak == 3)
        #expect(decoded.bestStreak == 5)
        #expect(decoded.charmsHeld == nil)
        #expect(decoded.charmUsedOn == nil)
    }
}
