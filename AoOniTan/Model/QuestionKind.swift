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
    case shikibetsu // 漢字識別（3級）
    case onkun     // 音読みと訓読み（準2級・2級）
    case yojiimi   // 四字熟語の意味（準2級・2級）
    case bushumei  // 部首名（5級・7級）
    case onkuntype // 音と訓の組み合わせ（5級・6級）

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
        case .shikibetsu: return "漢字識別"
        case .onkun: return "音読みと訓読み"
        case .yojiimi: return "四字熟語の意味"
        case .bushumei: return "部首名"
        case .onkuntype: return "音と訓"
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
        case .shikibetsu: return "見破りの間"
        case .onkun: return "音と訓の間"
        case .yojiimi: return "意味の間"
        case .bushumei: return "名前の間"
        case .onkuntype: return "読み分けの間"
        }
    }

    var instruction: String {
        switch self {
        case .yomi: return "青い字の読みは？"
        case .kaki: return "カタカナを漢字に直すと？"
        case .okuri: return "カタカナを漢字一字と送りがなに直すと？"
        case .doukun: return "カタカナにあてはまる漢字は？"
        case .jukugo: return "この熟語の構成は、ア〜オのどれ？"
        case .yoji: return "□に入る漢字は？"
        case .taigi: return "当てはまる熟語は？"
        case .bushu: return "この漢字の部首は？"
        case .goji: return "まちがって使われている漢字をタップして「この字にする」"
        case .shikibetsu: return "3つの□に共通して入る漢字は？"
        case .onkun: return "青い2つの語の読みは？（音読み・訓読み）"
        case .yojiimi: return "この意味にあてはまる四字熟語は？"
        case .bushumei: return "この漢字の部首の名前は？"
        case .onkuntype: return "青い熟語の読みは、ア〜エのどの組み合わせ？"
        }
    }

    /// 小学生向けの級（10〜8級）で出す、やさしい言い方の指示
    var kidInstruction: String {
        switch self {
        case .yomi: return "あおい 字の よみは？"
        case .kaki: return "カタカナを かん字に なおすと？"
        case .okuri: return "カタカナを かん字と おくりがなに なおすと？"
        case .doukun: return "カタカナに あう かん字は？"
        case .bushu: return "この かん字の ぶしゅは？"
        case .taigi: return "あてはまる ことばは？"
        default: return instruction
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
        case .shikibetsu: return "square.on.square"
        case .onkun: return "character.book.closed"
        case .yojiimi: return "text.magnifyingglass"
        case .bushumei: return "tag"
        case .onkuntype: return "arrow.triangle.branch"
        }
    }

    /// 選択肢をシャッフルしない形
    var keepsChoiceOrder: Bool { self == .jukugo || self == .onkuntype }

    /// 漢字を文と分けて大きく出す形
    var showsKanjiTile: Bool { self == .bushu || self == .bushumei }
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

/// 音と訓の4つの組み合わせ（本番と同じ記号）
enum OnkunType: String, CaseIterable {
    case a = "ア", i = "イ", u = "ウ", e = "エ"

    var explanation: String {
        switch self {
        case .a: return "音と音（音読み＋音読み）"
        case .i: return "音と訓（音読み＋訓読み）"
        case .u: return "訓と訓（訓読み＋訓読み）"
        case .e: return "訓と音（訓読み＋音読み）"
        }
    }

    static func label(for key: String) -> String {
        guard let t = OnkunType(rawValue: key) else { return key }
        return "\(t.rawValue)　\(t.explanation)"
    }
}
