import Foundation

/// 対応する級。まずは 3級・準2級・2級。
enum Grade: String, Codable, CaseIterable, Identifiable, Hashable {
    case g3 = "3"
    case p2 = "p2"
    case g2 = "2"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .g3: return "3級"
        case .p2: return "準2級"
        case .g2: return "2級"
        }
    }

    /// 青オニのキャラの変わり方
    var oniPersona: String {
        switch self {
        case .g3: return "やさしい兄貴"
        case .p2: return "ツッコミ芸人"
        case .g2: return "毒舌の先輩"
        }
    }

    var levelNote: String {
        switch self {
        case .g3: return "中学卒業程度"
        case .p2: return "高校在学程度"
        case .g2: return "高校卒業・大学・一般程度"
        }
    }
}
