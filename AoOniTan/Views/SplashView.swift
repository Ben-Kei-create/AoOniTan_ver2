import SwiftUI

/// 起動画面（青い炎）から、そのままホームへ溶けていく
struct SplashView: View {
    @State private var glow = false

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            Image("LaunchFlame")
                .resizable()
                .interpolation(.high)
                .frame(width: 80, height: 80)   // 起動画面と同じ大きさ（240px @3x）
                .scaleEffect(glow ? 1.12 : 1)
                .shadow(color: Ao.sky.opacity(glow ? 0.8 : 0), radius: glow ? 24 : 0)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6)) { glow = true }
        }
        .accessibilityHidden(true)
    }
}
