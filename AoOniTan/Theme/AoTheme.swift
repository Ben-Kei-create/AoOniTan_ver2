import SwiftUI

/// AoOniTan の色と文字。青を基調に、白いカードで読みやすく。
enum Ao {
    static let night = Color(red: 0.03, green: 0.08, blue: 0.24)   // #081440
    static let deep  = Color(red: 0.06, green: 0.18, blue: 0.52)   // #0F2E85
    static let blue  = Color(red: 0.12, green: 0.40, blue: 0.96)   // #1F66F5
    static let sky   = Color(red: 0.36, green: 0.66, blue: 1.00)   // #5CA8FF
    static let ice   = Color(red: 0.90, green: 0.95, blue: 1.00)   // #E6F2FF
    static let paper = Color(red: 0.97, green: 0.98, blue: 1.00)
    static let ink   = Color(red: 0.07, green: 0.10, blue: 0.20)
    static let inkSoft = Color(red: 0.36, green: 0.42, blue: 0.55)
    static let hit   = Color(red: 0.10, green: 0.72, blue: 0.80)   // 正解（青緑）
    static let miss  = Color(red: 0.96, green: 0.36, blue: 0.45)   // 不正解

    static var background: LinearGradient {
        LinearGradient(colors: [ice, paper, Color.white], startPoint: .top, endPoint: .bottom)
    }

    static var hero: LinearGradient {
        LinearGradient(colors: [blue, deep, night], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 妙にオシャレな英語例文用（New York のイタリック）
    static func english(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular, design: .serif).italic()
    }

    static func title(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .black, design: .rounded)
    }
}

struct AoCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Ao.deep.opacity(0.10), radius: 14, x: 0, y: 6)
            )
    }
}

struct AoPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Ao.hero)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

/// 今日の結果を並べる青いマス
struct MarkRow: View {
    let marks: [Bool]
    var total: Int = 10
    var size: CGFloat = 18

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { i in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(color(at: i))
                    .frame(width: size, height: size)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(total)問中\(marks.filter { $0 }.count)問正解")
    }

    private func color(at i: Int) -> Color {
        guard i < marks.count else { return Ao.ice }
        return marks[i] ? Ao.blue : Color.gray.opacity(0.25)
    }
}
