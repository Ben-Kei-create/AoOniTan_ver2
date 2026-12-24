import Foundation
import Observation

/// なかま内でだけ送る結果の文字列。答えは含めない。
enum ShareCard {
    static let header = "AoOniTan"

    static func text(record: DailyRecord, streak: Int, nickname: String, date: Date = Date()) -> String {
        let squares = record.marks.map { $0 ? "🟦" : "⬜️" }.joined()
        var lines = [
            "\(header) \(DayKey.short(for: date)) \(record.grade.title) \(record.score)/\(record.marks.count)",
            squares,
        ]
        if streak > 1 { lines.append("青い炎 \(streak)日連続") }
        lines.append("青オニ「\(record.oniLine)」")
        let name = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { lines.append("— \(name)") }
        return lines.joined(separator: "\n")
    }

    /// なかまから届いた文字列を読み取る（何件まとめて貼ってもよい）
    static func parse(_ pasted: String) -> [FriendEntry] {
        var entries: [FriendEntry] = []
        var current: FriendEntry?
        for raw in pasted.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix(header + " ") {
                if let c = current { entries.append(c) }
                current = parseHeader(line)
            } else if line.hasPrefix("— "), current != nil {
                current?.name = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("青い炎"), current != nil {
                current?.streak = Int(line.filter(\.isNumber)) ?? 0
            }
        }
        if let c = current { entries.append(c) }
        return entries
    }

    private static func parseHeader(_ line: String) -> FriendEntry? {
        // 例: "AoOniTan 12/24 準2級 8/10"
        let parts = line.split(separator: " ").map(String.init)
        guard parts.count >= 4 else { return nil }
        let scoreParts = parts[3].split(separator: "/")
        guard scoreParts.count == 2, let score = Int(scoreParts[0]), let total = Int(scoreParts[1]) else { return nil }
        let grade = Grade.allCases.first { $0.title == parts[2] }
        return FriendEntry(day: parts[1], gradeTitle: grade?.title ?? parts[2], score: score, total: total, name: "なかま", streak: 0)
    }
}

struct FriendEntry: Codable, Hashable, Identifiable {
    var day: String
    var gradeTitle: String
    var score: Int
    var total: Int
    var name: String
    var streak: Int

    var id: String { "\(day)-\(name)-\(gradeTitle)" }
}

/// 貼りつけたなかまの結果。端末の中だけに置く（どこにも送らない）。
@Observable
final class FriendBoard {
    private(set) var entries: [FriendEntry] = []
    @ObservationIgnored private let key = "ao.friends.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([FriendEntry].self, from: data) {
            entries = decoded
        }
    }

    /// 取りこんだ件数を返す
    @discardableResult
    func add(from pasted: String) -> Int {
        let new = ShareCard.parse(pasted)
        for entry in new {
            entries.removeAll { $0.id == entry.id }
            entries.append(entry)
        }
        // 古いものは30件を超えたら消す
        if entries.count > 30 { entries = Array(entries.suffix(30)) }
        save()
        return new.count
    }

    func entries(for day: String) -> [FriendEntry] {
        entries.filter { $0.day == day }.sorted { $0.score > $1.score }
    }

    func remove(_ entry: FriendEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
