import SwiftUI

@main
struct AoOniTanApp: App {
    @State private var bank = QuestionBank()
    @State private var store = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(bank)
                .environment(store)
                .preferredColorScheme(.light)
                .tint(Ao.blue)
        }
    }
}
