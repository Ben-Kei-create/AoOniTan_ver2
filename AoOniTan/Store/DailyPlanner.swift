import Foundation

/// 出題の組み立て
enum DailyPlanner {
    static let size = 10

    /// 今日の青オニ戦。同じ日・同じ級なら同じ10問になる（なかまと比べられる）。
    static func daily(bank: QuestionBank, grade: Grade, date: Date = Date()) -> [Question] {
        var rng = SeededGenerator(seed: StableHash.of("\(DayKey.string(for: date))-\(grade.rawValue)"))
        let pool = bank.questions(grade: grade).shuffled(using: &rng)
        return pickWithVariety(from: pool, count: size)
    }

    /// 道場や「もう10問」用。忘れかけ → まだ見ていない → まちがえた の順に出す。
    static func practice(bank: QuestionBank, store: ProgressStore, grade: Grade,
                         kind: QuestionKind? = nil, now: Date = Date()) -> [Question] {
        var rng = SystemRandomNumberGenerator()
        let pool = bank.questions(grade: grade, kind: kind).shuffled(using: &rng)
        let due = pool.filter { store.isDue($0.id, now: now) }
            .sorted { store.box(of: $0.id) < store.box(of: $1.id) }
        let unseen = pool.filter { !store.isSeen($0.id) }
        let rest = pool.sorted { store.box(of: $0.id) < store.box(of: $1.id) }
        var picked: [Question] = []
        for q in due + unseen + rest where !picked.contains(q) {
            picked.append(q)
            if picked.count == size { break }
        }
        return kind == nil ? pickWithVariety(from: picked + pool, count: min(size, pool.count)) : picked
    }

    /// まちがえた問題だけ
    static func weak(bank: QuestionBank, store: ProgressStore, grade: Grade) -> [Question] {
        bank.questions(grade: grade)
            .filter { store.misses(of: $0.id) > 0 && store.box(of: $0.id) < 3 }
            .sorted { store.misses(of: $0.id) > store.misses(of: $1.id) }
            .prefix(size)
            .map { $0 }
    }

    /// 同じ形が続きすぎないように、形ごとに順に取る
    private static func pickWithVariety(from pool: [Question], count: Int) -> [Question] {
        var buckets: [QuestionKind: [Question]] = [:]
        var order: [QuestionKind] = []
        var seen = Set<String>()
        for q in pool where !seen.contains(q.id) {
            seen.insert(q.id)
            if buckets[q.kind] == nil { order.append(q.kind) }
            buckets[q.kind, default: []].append(q)
        }
        var result: [Question] = []
        while result.count < count {
            var progressed = false
            for kind in order {
                guard var list = buckets[kind], !list.isEmpty else { continue }
                result.append(list.removeFirst())
                buckets[kind] = list
                progressed = true
                if result.count == count { break }
            }
            if !progressed { break }
        }
        return result
    }
}

/// 日付から毎回同じ並びを作るための乱数（SplitMix64）
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// 起動ごとに変わらないハッシュ（FNV-1a）
enum StableHash {
    static func of(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01B3
        }
        return hash
    }
}
