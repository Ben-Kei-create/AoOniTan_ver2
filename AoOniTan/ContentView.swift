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
    @Environment(ProgressStore.self) private var store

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
        // 中身が画面に収まるときは、引っぱっても動かない（下に空白が出ない）
        .scrollBounceBehavior(.basedOnSize)
        // ウィジェットをタップしたら、今日の青オニ戦へまっすぐ（終えていればホーム）
        .onOpenURL { url in
            guard url.scheme == "aoonitan", url.host == "daily" else { return }
            if store.todayRecord() == nil {
                path = [.quiz(QuizConfig(mode: .daily, grade: store.grade))]
            } else {
                path = []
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
