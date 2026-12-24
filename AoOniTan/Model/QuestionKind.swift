import Foundation

/// 出題の形。本番の大問に対応させつつ、答え方は AoOniTan 流にしている。
enum QuestionKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case yomi      // 読み
    case kaki      // 書き取り
    case okuri     // 漢字と送りがな
    case doukun    // 同音・同訓異字
    case jukugo    // 熟語の構成
    case yoji      // 四字熟語
    case taigi     // 対義語・類義語
    case bushu     // 部首
    case goji      // 誤字訂正

    var id: String { rawValue }

    /// 本番の大問名
    var title: String {
        switch self {
        case .yomi: return "読み"
        case .kaki: return "書き取り"
        case .okuri: return "送りがな"
        case .doukun: return "同音・同訓異字"
        case .jukugo: return "熟語の構成"
        case .yoji: return "四字熟語"
        case .taigi: return "対義語・類義語"
        case .bushu: return "部首"
        case .goji: return "誤字訂正"
        }
    }

    /// 道場の名前（OniTan の道場を引きつぐ）
    var dojoName: String {
        switch self {
        case .yomi: return "読みの間"
        case .kaki: return "書きの間"
        case .okuri: return "送りがなの間"
        case .doukun: return "同音の間"
        case .jukugo: return "組み立ての間"
        case .yoji: return "四字の間"
        case .taigi: return "反対の間"
        case .bushu: return "部首の間"
        case .goji: return "ツッコミの間"
        }
    }

    var instruction: String {
        switch self {
        case .yomi: return "青い字の読みを選べ"
        case .kaki: return "カタカナを漢字にすると？"
        case .okuri: return "漢字と送りがなの正しい組み合わせは？"
        case .doukun: return "カタカナに当てはまる漢字は？"
        case .jukugo: return "この熟語の組み立ては？"
        case .yoji: return "□に入る漢字は？"
        case .taigi: return "当てはまる熟語を選べ"
        case .bushu: return "この漢字の部首は？"
        case .goji: return "青オニのボケ（まちがった字）をタップしてツッコめ"
        }
    }

    var symbol: String {
        switch self {
        case .yomi: return "eye"
        case .kaki: return "pencil.line"
        case .okuri: return "textformat.abc"
        case .doukun: return "waveform"
        case .jukugo: return "square.split.2x1"
        case .yoji: return "square.grid.2x2"
        case .taigi: return "arrow.left.arrow.right"
        case .bushu: return "puzzlepiece"
        case .goji: return "hand.point.up.left"
        }
    }

    /// 選択肢をシャッフルしない形
    var keepsChoiceOrder: Bool { self == .jukugo }
}

/// 熟語の構成の5つの型（本番と同じ記号）
enum JukugoType: String, CaseIterable {
    case a = "ア", i = "イ", u = "ウ", e = "エ", o = "オ"

    var explanation: String {
        switch self {
        case .a: return "同じような意味の字を重ねた（岩石）"
        case .i: return "反対・対応の意味の字を重ねた（高低）"
        case .u: return "上の字が下の字を修飾している（洋画）"
        case .e: return "下の字が上の字の目的語・補語（着席）"
        case .o: return "上の字が下の字の意味を打ち消す（非常）"
        }
    }

    static func label(for key: String) -> String {
        guard let t = JukugoType(rawValue: key) else { return key }
        return "\(t.rawValue)　\(t.explanation)"
    }
}
