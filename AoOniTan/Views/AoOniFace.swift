import SwiftUI

/// 仮の青オニ。本番の絵ができたら Assets の "AoOni_*" に差し替える（ArtworkPrompts/IMAGE_LIST.md）。
struct AoOniFace: View {
    enum Mood { case smug, happy, shocked }
    var mood: Mood = .smug
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            // ツノ
            HStack(spacing: size * 0.34) {
                Horn().fill(Color.white).frame(width: size * 0.18, height: size * 0.26)
                Horn().fill(Color.white).frame(width: size * 0.18, height: size * 0.26)
            }
            .offset(y: -size * 0.42)

            Circle()
                .fill(Ao.hero)
                .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: size * 0.04))

            VStack(spacing: size * 0.08) {
                HStack(spacing: size * 0.2) {
                    eye
                    eye
                }
                mouth
            }
            .offset(y: size * 0.04)
        }
        .frame(width: size, height: size * 1.2)
        .accessibilityHidden(true)
    }

    private var eye: some View {
        Group {
            switch mood {
            case .shocked:
                Circle().fill(Color.white).frame(width: size * 0.16, height: size * 0.16)
            case .happy:
                Capsule().fill(Color.white).frame(width: size * 0.16, height: size * 0.05)
            case .smug:
                Capsule().fill(Color.white).frame(width: size * 0.15, height: size * 0.09)
            }
        }
    }

    private var mouth: some View {
        Group {
            switch mood {
            case .shocked:
                Ellipse().fill(Color.white).frame(width: size * 0.14, height: size * 0.16)
            case .happy:
                Capsule().fill(Color.white).frame(width: size * 0.34, height: size * 0.1)
            case .smug:
                Capsule().fill(Color.white).frame(width: size * 0.24, height: size * 0.06)
                    .rotationEffect(.degrees(-8))
            }
        }
    }
}

private struct Horn: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

#Preview {
    HStack { AoOniFace(mood: .smug); AoOniFace(mood: .happy); AoOniFace(mood: .shocked) }
}
