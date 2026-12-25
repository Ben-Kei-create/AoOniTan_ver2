import SwiftUI

@main
struct AoOniTanApp: App {
    @State private var bank = QuestionBank()
    @State private var store = ProgressStore()
    @State private var purchases = Purchases()
    @State private var showSplash = true
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var adConsent = AdConsentManager()

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(bank)
                    .environment(store)
                    .environment(purchases)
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
            .task { await purchases.start() }
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .active {
                    store.refreshDay()
                    AppSync.refresh(bank: bank, store: store)
                }
            }
            .onChange(of: store.grade) { _, _ in AppSync.refresh(bank: bank, store: store) }
        }
    }
}
