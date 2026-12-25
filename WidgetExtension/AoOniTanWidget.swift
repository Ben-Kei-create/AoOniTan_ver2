import WidgetKit
import SwiftUI

// AoOniTan のホーム画面ウィジェット（今日の1問と連続日数）。
// Xcode で Widget Extension「AoOniTanWidget」を作り、自動で作られた .swift をこのファイルに入れかえる。
// 手順は docs/BUILD.md の「ウィジェット」。

/// アプリ側（AoOniTan/Features/WidgetBridge.swift）と同じ形
nonisolated struct WidgetSnapshot: Codable {
    var day: String
    var gradeTitle: String
    var streak: Int
    var doneToday: Bool
    var score: Int?
    var kindTitle: String
    var instruction: String
    var sentence: String
}

private let appGroup = "group.com.fumiakiMogi777.AoOniTan"
private let snapshotKey = "ao.widget.v1"

nonisolated struct AoEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

nonisolated struct AoProvider: TimelineProvider {
    func placeholder(in context: Context) -> AoEntry {
        AoEntry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (AoEntry) -> Void) {
        completion(AoEntry(date: .now, snapshot: load() ?? .sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AoEntry>) -> Void) {
        let entry = AoEntry(date: .now, snapshot: load())
        // 日付が変わったら読みなおす（中身はアプリを開くたびに更新される）
        let tomorrow = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
        completion(Timeline(entries: [entry], policy: .after(tomorrow)))
    }

    private func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

private enum WColor {
    static let deep = Color(red: 0.06, green: 0.18, blue: 0.52)
    static let blue = Color(red: 0.16, green: 0.42, blue: 0.95)
    static let sky = Color(red: 0.36, green: 0.66, blue: 1.00)
    static let ice = Color(red: 0.90, green: 0.95, blue: 1.00)
}

/// アプリの DayKey と同じ形（yyyy-MM-dd、端末の暦）
private func widgetDayKey(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

struct AoWidgetView: View {
    let entry: AoEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    /// 0時をまたいでアプリをまだ開いていないときは、前の日の中身を出さない
    private var snapshot: WidgetSnapshot? {
        guard var s = entry.snapshot else { return nil }
        let today = widgetDayKey(entry.date)
        if s.day == today { return s }
        let yesterday = widgetDayKey(entry.date.addingTimeInterval(-86_400))
        if !(s.day == yesterday && s.doneToday) { s.streak = 0 }
        s.doneToday = false
        s.score = nil
        s.sentence = ""
        return s
    }

    var body: some View {
        let s = snapshot
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(WColor.sky)
                Text("\(s?.streak ?? 0)日")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                Spacer()
                Text(s?.gradeTitle ?? "")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .opacity(0.8)
            }
            .foregroundStyle(.white)

            if let s, !s.sentence.isEmpty {
                Text(s.instruction)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                Text(s.sentence)
                    .font(.system(size: family == .systemSmall ? 13 : 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(family == .systemSmall ? 4 : 3)
                    .minimumScaleFactor(0.8)
            } else {
                Text("アプリを開くと、今日の1問が出ます。")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 0)
            Text(statusLine(s))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(renderingMode == .fullColor ? WColor.deep : .white)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Capsule().fill(renderingMode == .fullColor ? Color.white : Color.white.opacity(0.25)))
        }
        .widgetURL(URL(string: "aoonitan://daily"))
        .containerBackground(for: .widget) {
            LinearGradient(colors: [WColor.blue, WColor.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private func statusLine(_ s: WidgetSnapshot?) -> String {
        guard let s else { return "今日の青オニ戦" }
        if s.doneToday, let score = s.score { return "今日は \(score)/10 済み" }
        return "今日の青オニ戦、まだ"
    }
}

@main
struct AoOniTanWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AoOniTanWidget", provider: AoProvider()) { entry in
            AoWidgetView(entry: entry)
        }
        .configurationDisplayName("今日の1問")
        .description("今日の青オニ戦の1問目と、青い炎の連続日数。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

extension WidgetSnapshot {
    nonisolated static let sample = WidgetSnapshot(
        day: "", gradeTitle: "3級", streak: 3, doneToday: false, score: nil,
        kindTitle: "読み", instruction: "［ ］の読みは？",
        sentence: "青オニは泣いているブロッコリーを［慰める］ため、一晩中ラップを歌った。")
}
