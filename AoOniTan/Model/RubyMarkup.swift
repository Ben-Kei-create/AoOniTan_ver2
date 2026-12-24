import Foundation

/// ルビ記法の読み取り
///  - `{漢字|かんじ}` … 漢字の上にフリガナ
///  - `[[ ]]` … 出題箇所（青く強調。読み問題ではフリガナを隠す）
enum RubyToken: Hashable {
    case plain(String)
    case ruby(base: String, reading: String)
    case target(String)
}

/// 画面に並べる最小単位。ふつうの文字は1字ずつ、ルビと出題箇所はまとまりで。
struct RubyUnit: Identifiable, Hashable {
    let id: Int
    let base: String
    let reading: String?
    let isTarget: Bool
}

enum RubyMarkup {
    static func parse(_ source: String) -> [RubyToken] {
        var tokens: [RubyToken] = []
        var buffer = ""
        var i = source.startIndex

        while i < source.endIndex {
            let c = source[i]
            if c == "{", let close = source[i...].firstIndex(of: "}") {
                let inner = source[source.index(after: i)..<close]
                if let bar = inner.firstIndex(of: "|") {
                    if !buffer.isEmpty { tokens.append(.plain(buffer)); buffer = "" }
                    let base = String(inner[..<bar])
                    let reading = String(inner[inner.index(after: bar)...])
                    tokens.append(.ruby(base: base, reading: reading))
                    i = source.index(after: close)
                    continue
                }
            }
            if c == "[", source[i...].hasPrefix("[["),
               let end = source.range(of: "]]", range: i..<source.endIndex) {
                if !buffer.isEmpty { tokens.append(.plain(buffer)); buffer = "" }
                let start = source.index(i, offsetBy: 2)
                tokens.append(.target(String(source[start..<end.lowerBound])))
                i = end.upperBound
                continue
            }
            buffer.append(c)
            i = source.index(after: i)
        }
        if !buffer.isEmpty { tokens.append(.plain(buffer)) }
        return tokens
    }

    static func units(_ source: String) -> [RubyUnit] {
        var result: [RubyUnit] = []
        var n = 0
        for token in parse(source) {
            switch token {
            case .plain(let text):
                for ch in text {
                    result.append(RubyUnit(id: n, base: String(ch), reading: nil, isTarget: false))
                    n += 1
                }
            case .ruby(let base, let reading):
                result.append(RubyUnit(id: n, base: base, reading: reading, isTarget: false))
                n += 1
            case .target(let text):
                result.append(RubyUnit(id: n, base: text, reading: nil, isTarget: true))
                n += 1
            }
        }
        return result
    }

    /// ルビを外した文（シェアや読み上げ用）
    static func plainText(_ source: String) -> String {
        parse(source).map { token -> String in
            switch token {
            case .plain(let t): return t
            case .ruby(let base, _): return base
            case .target(let t): return t
            }
        }.joined()
    }
}
