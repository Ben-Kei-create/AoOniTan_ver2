import SwiftUI

/// 青オニの絵（Assets の AoOniSmug / AoOniShocked / AoOniHappy）
struct AoOniFace: View {
    enum Mood {
        case smug      // 腕組みのすまし顔
        case shocked   // 驚き顔
        case happy     // 青い炎を持って笑う

        var assetName: String {
            switch self {
            case .smug: return "AoOniSmug"
            case .shocked: return "AoOniShocked"
            case .happy: return "AoOniHappy"
            }
        }
    }

    var mood: Mood = .smug
    var size: CGFloat = 56

    var body: some View {
        Image(mood.assetName)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack { AoOniFace(mood: .smug, size: 100); AoOniFace(mood: .shocked, size: 100); AoOniFace(mood: .happy, size: 100) }
}
