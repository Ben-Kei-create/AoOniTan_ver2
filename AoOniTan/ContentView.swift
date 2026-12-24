import SwiftUI

/// 画面遷移の行き先
enum Route: Hashable {
    case quiz(QuizConfig)
    case dojo
    case friends
    case settings
}

struct ContentView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(path: $path)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .quiz(let config):
                        QuizView(config: config, path: $path)
                    case .dojo:
                        DojoView(path: $path)
                    case .friends:
                        FriendsView()
                    case .settings:
                        SettingsView()
                    }
                }
        }
    }
}

#Preview {
    ContentView()
        .environment(QuestionBank())
        .environment(ProgressStore())
        .environment(Purchases())
        .environmentObject(AdConsentManager())
}
