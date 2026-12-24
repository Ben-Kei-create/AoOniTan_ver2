import SwiftUI

@main
struct AoOniTanApp: App {
    @State private var bank = QuestionBank()
    @State private var store = ProgressStore()
    @State private var showSplash = true
    @StateObject private var adConsent = AdConsentManager()

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(bank)
                    .environment(store)
                    .environmentObject(adConsent)
                if showSplash {
                    SplashView()
                        .transition(.opacity.combined(with: .scale(scale: 1.04)))
                        .zIndex(1)
                }
            }
            .preferredColorScheme(.light)
            .tint(Ao.blue)
            .task {
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.smooth(duration: 0.6)) { showSplash = false }
                await adConsent.prepareIfNeeded()
            }
        }
    }
}
