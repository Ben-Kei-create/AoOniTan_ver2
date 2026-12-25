import Foundation
import Testing
@testable import AoOniTan

@MainActor
@Suite("出題の組み立て（DailyPlanner）", .serialized)
struct DailyPlannerTests {

    private var christmas: Date { Fixtures.day(2026, 12, 25) }
    private var nextDay: Date { Fixtures.day(2026, 12, 26) }

    @Test("今日の10問：どの級でも10問そろい、級をまたがず、重複しない")
    func dailyHasTenQuestionsInGrade() {
        for grade in Grade.allCases {
            let picked = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: christmas)
            #expect(picked.count == DailyPlanner.size, "\(grade.title)")
            #expect(picked.allSatisfy { $0.grade == grade }, "\(grade.title) に別の級がまざった")
            #expect(Set(picked.map(\.id)).count == picked.count, "\(grade.title) に重複")
        }
    }

    @Test("同じ日・同じ級なら同じ10問（同じ日の別の時刻、読み直した QuestionBank でも）")
    func dailyIsStableForSameDay() {
        let reloaded = QuestionBank(bundle: Fixtures.appBundle)
        let morning = Fixtures.day(2026, 12, 25, hour: 7)
        let night = Fixtures.day(2026, 12, 25, hour: 22)
        for grade in Grade.allCases {
            let a = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: christmas).map(\.id)
            let b = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: christmas).map(\.id)
            let c = DailyPlanner.daily(bank: reloaded, grade: grade, date: morning).map(\.id)
            let d = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: night).map(\.id)
            #expect(a == b, "\(grade.title)")
            #expect(a == c, "\(grade.title)")
            #expect(a == d, "\(grade.title)")
        }
    }

    @Test("日が違えば10問が変わる")
    func dailyChangesWithDay() {
        for grade in Grade.allCases {
            let a = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: christmas).map(\.id)
            let b = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: nextDay).map(\.id)
            #expect(a != b, "\(grade.title) が2日続けて同じ10問")
        }
    }

    @Test("同じ日でも級が違えば別の10問")
    func dailyDiffersByGrade() {
        let g3 = DailyPlanner.daily(bank: Fixtures.bank, grade: .g3, date: christmas).map(\.id)
        let p2 = DailyPlanner.daily(bank: Fixtures.bank, grade: .p2, date: christmas).map(\.id)
        #expect(Set(g3).isDisjoint(with: p2))
    }

    @Test("今日の10問は形がかたよらない（形ごとの数の差は1まで）")
    func dailyMixesKinds() {
        for grade in Grade.allCases {
            let picked = DailyPlanner.daily(bank: Fixtures.bank, grade: grade, date: christmas)
            var counts: [QuestionKind: Int] = [:]
            for q in picked { counts[q.kind, default: 0] += 1 }
            let available = Fixtures.bank.kinds(in: grade).count
            #expect(counts.count == min(available, DailyPlanner.size), "\(grade.title) の形の数")
            let values = Array(counts.values)
            #expect((values.max() ?? 0) - (values.min() ?? 0) <= 1, "\(grade.title) の形がかたよっている: \(counts)")
        }
    }

    @Test("もう10問：まだ何も解いていなければ10問そろう（級をまたがず、重複しない）")
    func practiceWithFreshStore() throws {
        try withIsolatedStore { store in
            for grade in Grade.allCases {
                let picked = DailyPlanner.practice(bank: Fixtures.bank, store: store, grade: grade)
                #expect(picked.count == DailyPlanner.size, "\(grade.title)")
                #expect(picked.allSatisfy { $0.grade == grade })
                #expect(Set(picked.map(\.id)).count == picked.count)
            }
        }
    }

    @Test("道場：その形だけを出し、問題が10問より少なければあるだけ出す")
    func practiceForOneKind() throws {
        try withIsolatedStore { store in
            for grade in Grade.allCases {
                for kind in Fixtures.bank.kinds(in: grade) {
                    let pool = Fixtures.bank.questions(grade: grade, kind: kind)
                    let picked = DailyPlanner.practice(bank: Fixtures.bank, store: store, grade: grade, kind: kind)
                    #expect(picked.count == min(DailyPlanner.size, pool.count), "\(grade.title) \(kind.title)")
                    #expect(picked.allSatisfy { $0.grade == grade && $0.kind == kind })
                    #expect(Set(picked.map(\.id)).count == picked.count)
                }
            }
        }
    }

    @Test("道場：出題の時期が来た問題（まちがえて10分たった問題）を先に出す")
    func practicePutsDueFirst() throws {
        try withIsolatedStore { store in
            let pool = Fixtures.bank.questions(grade: .g3, kind: .yomi)
            let missed = try #require(pool.last)
            store.record(missed, correct: false, now: christmas)
            let later = christmas.addingTimeInterval(60 * 60)
            let picked = DailyPlanner.practice(bank: Fixtures.bank, store: store, grade: .g3, kind: .yomi, now: later)
            #expect(picked.first?.id == missed.id)
        }
    }

    @Test("復習：まちがえた問題だけを、まちがえた回数の多い順に。身についた問題（箱3以上）は出さない")
    func weakListsMissedQuestions() throws {
        try withIsolatedStore { store in
            let pool = Fixtures.bank.questions(grade: .g4)
            try #require(pool.count >= 3)
            let twice = pool[0], once = pool[1], recovered = pool[2]
            store.record(twice, correct: false, now: christmas)
            store.record(twice, correct: false, now: christmas)
            store.record(once, correct: false, now: christmas)
            store.record(recovered, correct: false, now: christmas)
            for _ in 0..<3 { store.record(recovered, correct: true, now: christmas) }
            #expect(store.box(of: recovered.id) == 3)

            let weak = DailyPlanner.weak(bank: Fixtures.bank, store: store, grade: .g4)
            #expect(weak.map(\.id) == [twice.id, once.id])
            // 別の級には出てこない
            #expect(DailyPlanner.weak(bank: Fixtures.bank, store: store, grade: .g3).isEmpty)
        }
    }
}

@MainActor
@Suite("乱数とハッシュ（SeededGenerator・StableHash）")
struct SeedTests {

    @Test("StableHash は FNV-1a 64bit（起動ごとに変わらない）")
    func fnv1aVectors() {
        let emptyHash: UInt64 = 0xcbf2_9ce4_8422_2325
        let aHash: UInt64 = 0xaf63_dc4c_8601_ec8c
        #expect(StableHash.of("") == emptyHash)
        #expect(StableHash.of("a") == aHash)
        #expect(StableHash.of("2026-12-25-3") == StableHash.of("2026-12-25-3"))
        #expect(StableHash.of("2026-12-25-3") != StableHash.of("2026-12-26-3"))
    }

    @Test("SeededGenerator は SplitMix64（同じ種なら同じ並び）")
    func splitMixVectors() {
        let first: UInt64 = 0xe220_a839_7b1d_cdaf
        let second: UInt64 = 0x6e78_9e6a_a1b9_65f4
        var g = SeededGenerator(seed: 0)
        let out1 = g.next()
        let out2 = g.next()
        #expect(out1 == first)
        #expect(out2 == second)

        var a = SeededGenerator(seed: 42)
        var b = SeededGenerator(seed: 42)
        let left = (0..<20).map { _ in a.next() }
        let right = (0..<20).map { _ in b.next() }
        #expect(left == right)

        var x = SeededGenerator(seed: 42)
        var y = SeededGenerator(seed: 43)
        let fromX = x.next()
        let fromY = y.next()
        #expect(fromX != fromY)
    }
}
