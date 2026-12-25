import Foundation

/// 対応する級。10級〜2級。並び順は易しい順（級の選び方もこの順に並ぶ）。
enum Grade: String, Codable, CaseIterable, Identifiable, Hashable {
    case g10 = "10"
    case g9 = "9"
    case g8 = "8"
    case g7 = "7"
    case g6 = "6"
    case g5 = "5"
    case g4 = "4"
    case g3 = "3"
    case p2 = "p2"
    case g2 = "2"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .p2: return "準2級"
        default: return "\(rawValue)級"
        }
    }

    /// 青オニのキャラの変わり方
    var oniPersona: String {
        switch self {
        case .g10, .g9, .g8: return "ゆかいな友だち"
        case .g7, .g6, .g5, .g4, .g3: return "やさしい兄貴"
        case .p2: return "ツッコミ芸人"
        case .g2: return "毒舌の先輩"
        }
    }

    var levelNote: String {
        switch self {
        case .g10: return "小学校1年修了程度"
        case .g9: return "小学校2年修了程度"
        case .g8: return "小学校3年修了程度"
        case .g7: return "小学校4年修了程度"
        case .g6: return "小学校5年修了程度"
        case .g5: return "小学校6年修了程度"
        case .g4: return "中学校在学程度"
        case .g3: return "中学卒業程度"
        case .p2: return "高校在学程度"
        case .g2: return "高校卒業・大学・一般程度"
        }
    }

    /// 小学生向けの級（セリフをやさしくする）
    var isKids: Bool { [.g10, .g9, .g8].contains(self) }
}
