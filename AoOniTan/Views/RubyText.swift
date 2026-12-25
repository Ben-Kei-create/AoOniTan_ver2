import SwiftUI

/// フリガナつきの文。出題箇所は青く強調し、誤字訂正では字をタップできる。
struct RubyText: View {
    let markup: String
    var showRuby: Bool = true
    var size: CGFloat = 22
    /// 読み問題の答え合わせ後に、出題箇所の上に出す読み
    var targetReading: String? = nil
    /// 出題箇所が2つ以上のとき、順に出す読み（音読みと訓読み）
    var targetReadings: [String]? = nil
    /// 四字熟語の□に、答え合わせのあとで入れる字
    var blankFill: String? = nil
    /// この字をふくむ言葉を青くする（部首の問題）
    var highlight: String? = nil
    var tappable: Bool = false
    var selectedID: Int? = nil
    /// 誤字訂正で、いま選んでいる（まだ決めていない）単位
    /// （メンバーごとのイニシャライザは宣言順に渡すので、呼び出し側と同じ順に置く）
    var pickedID: Int? = nil
    var correctID: Int? = nil
    var onTap: ((RubyUnit) -> Void)? = nil

    var body: some View {
        let units = RubyMarkup.units(markup)
        let order = Dictionary(uniqueKeysWithValues: units.filter(\.isTarget).enumerated().map { ($1.id, $0) })
        FlowLayout(spacing: 0, lineSpacing: 6) {
            ForEach(units) { unit in
                if tappable && !isPunctuation(unit.base) {
                    Button { onTap?(unit) } label: { cell(unit, targetIndex: order[unit.id]) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(unit.reading.map { "\(unit.base)、\($0)" } ?? unit.base)
                } else {
                    cell(unit, targetIndex: order[unit.id])
                }
            }
        }
        .accessibilityElement(children: tappable ? .contain : .ignore)
        .accessibilityLabel(tappable ? "" : spokenText)
    }

    @ViewBuilder
    private func cell(_ unit: RubyUnit, targetIndex: Int?) -> some View {
        let reading: String = {
            if unit.isTarget {
                if let list = targetReadings, let i = targetIndex, i < list.count { return list[i] }
                return targetReading ?? ""
            }
            return showRuby ? (unit.reading ?? "") : ""
        }()
        VStack(spacing: 0) {
            Text(reading.isEmpty ? " " : reading)
                .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
                .foregroundStyle(unit.isTarget ? Ao.blue : Ao.inkSoft)
                .lineLimit(1)
                .fixedSize()
            if unit.isTarget {
                targetBody(unit.base)
            } else {
                Text(unit.base)
                    .font(.system(size: size, weight: isHighlighted(unit) ? .bold : .medium))
                    .foregroundStyle(isHighlighted(unit) ? Ao.blue : Ao.ink)
                    .fixedSize()
            }
        }
        .padding(.horizontal, unit.isTarget ? 3 : 0)
        .padding(.horizontal, tappable ? 2 : 0)
        .padding(.vertical, tappable ? 4 : 0)
        .contentShape(Rectangle())
        .background {
            if unit.id == correctID {
                RoundedRectangle(cornerRadius: 6).fill(Ao.hit.opacity(0.25))
            } else if unit.id == selectedID {
                RoundedRectangle(cornerRadius: 6).fill(Ao.miss.opacity(0.25))
            } else if unit.id == pickedID {
                RoundedRectangle(cornerRadius: 6).fill(Ao.sky.opacity(0.3))
            }
        }
    }

    /// VoiceOver で読む文。フリガナのある語は読みで読み、推測による読みまちがいを防ぐ。
    private var spokenText: String {
        RubyMarkup.parse(markup).map { token -> String in
            switch token {
            case .plain(let text): return text
            case .ruby(_, let reading): return reading
            case .target(let text): return "、\(text.replacingOccurrences(of: "□", with: "空欄"))、"
            }
        }.joined()
    }

    private func isHighlighted(_ unit: RubyUnit) -> Bool {
        guard let highlight, !highlight.isEmpty else { return false }
        return unit.base.contains(highlight)
    }

    /// 出題箇所。□は空欄の枠として描く。答え合わせのあとは、□に答えの字を順に入れる。
    private func targetBody(_ text: String) -> some View {
        let chars = Array(text)
        let fills = Array(blankFill ?? "")
        var blankOrder: [Int: Int] = [:]
        var n = 0
        for (i, ch) in chars.enumerated() where ch == "□" {
            blankOrder[i] = n
            n += 1
        }
        let order = blankOrder
        let blankCount = n
        return HStack(spacing: 2) {
            ForEach(Array(chars.enumerated()), id: \.offset) { i, ch in
                if ch == "□" {
                    let fill: String? = {
                        guard let k = order[i] else { return nil }
                        if fills.count == blankCount, k < fills.count { return String(fills[k]) }
                        return k == 0 && !fills.isEmpty ? String(fills) : nil
                    }()
                    ZStack {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(fill == nil ? Color.white : Ao.hit.opacity(0.18))
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Ao.blue, style: StrokeStyle(lineWidth: 2, dash: fill == nil ? [4, 3] : []))
                        if let fill {
                            Text(fill)
                                .font(.system(size: size * 0.9, weight: .heavy))
                                .foregroundStyle(Ao.deep)
                        }
                    }
                    .frame(width: size * 1.15, height: size * 1.15)
                } else {
                    Text(String(ch))
                        .font(.system(size: size, weight: .heavy))
                        .foregroundStyle(Ao.blue)
                        .fixedSize()
                }
            }
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Ao.ice))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Ao.blue).frame(height: 2).padding(.horizontal, 4)
        }
    }

    private func isPunctuation(_ s: String) -> Bool {
        "、。！？「」（）・…ー 　".contains(s)
    }
}

#Preview {
    RubyText(markup: "{青|あお}オニが[[ナグサ]]めてくれたが、{目|め}は{笑|わら}っていなかった。")
        .padding()
}
