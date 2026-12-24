import SwiftUI

/// シェア用の1枚画像（4:5）。シュールな例文と青オニの絵、今日の結果。答えは入れない。
struct ShareCardView: View {
    let record: DailyRecord
    let streak: Int
    let nickname: String
    let sentence: String?
    let english: String?

    private var mood: AoOniFace.Mood {
        let total = max(record.marks.count, 1)
        if record.score == total { return .happy }
        if Double(record.score) / Double(total) >= 0.7 { return .shocked }
        return .smug
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Ao.hero
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("AoOniTan")
                        .font(Ao.title(26))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(record.grade.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Ao.deep)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(.white))
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(record.score)")
                        .font(Ao.title(64))
                    Text("/ \(record.marks.count)")
                        .font(Ao.title(26))
                        .opacity(0.8)
                }
                .foregroundStyle(.white)

                HStack(spacing: 4) {
                    ForEach(Array(record.marks.enumerated()), id: \.offset) { _, hit in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(hit ? Color.white : Color.white.opacity(0.25))
                            .frame(width: 22, height: 22)
                    }
                }

                if let sentence {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("今日の迷例文")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.sky)
                        Text(sentence)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Ao.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if let english {
                            Text(english)
                                .font(Ao.english(12))
                                .foregroundStyle(Ao.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
                    .padding(.trailing, 70)
                }

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 4) {
                    Text("青オニ「\(record.oniLine)」")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.trailing, 120)
                    HStack(spacing: 8) {
                        if streak > 1 {
                            Text("青い炎 \(streak)日連続")
                        }
                        if !nickname.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text("— \(nickname)")
                        }
                    }
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(22)

            AoOniFace(mood: mood, size: 150)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .offset(x: 8, y: 10)
        }
        .frame(width: 360, height: 450)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .environment(\.colorScheme, .light)
    }
}

enum ShareImage {
    /// 画像にする（3倍で書き出し）
    static func render(record: DailyRecord, streak: Int, nickname: String, featured: Question?) -> Image? {
        let view = ShareCardView(
            record: record,
            streak: streak,
            nickname: nickname,
            sentence: featured.map { RubyMarkup.plainText($0.prompt).replacingOccurrences(of: "[[", with: "").replacingOccurrences(of: "]]", with: "") },
            english: featured?.en
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard let cg = renderer.cgImage else { return nil }
        return Image(decorative: cg, scale: 3)
    }
}
