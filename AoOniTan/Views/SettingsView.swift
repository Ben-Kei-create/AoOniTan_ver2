import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @EnvironmentObject private var adConsent: AdConsentManager
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        Form {
            Section("なまえ") {
                TextField("シェアに出る名前（空でもOK）", text: $store.nickname)
            }
            Section("表示") {
                Toggle("フリガナを振る", isOn: $store.showRuby)
                Toggle("英語の例文を出す", isOn: $store.showEnglish)
            }
            Section {
                Text("同じ Apple アカウントの iPhone・iPad・Mac で、記録が自動でそろいます（iCloud）。")
                    .font(.footnote)
                    .foregroundStyle(Ao.inkSoft)
            } header: {
                Text("複数の端末")
            }
            Section {
                Text("問題は公的な資料と照らし合わせて、順次確かめています。おかしな問題を見つけたら教えてください。")
                    .font(.footnote)
                    .foregroundStyle(Ao.inkSoft)
            } header: {
                Text("問題について")
            }
            if adConsent.privacyOptionsRequired {
                Section("広告") {
                    Button("広告のプライバシー設定") {
                        Task { await adConsent.presentPrivacyOptionsFormIfRequired() }
                    }
                }
            }
            Section {
                Button("記録をすべて消す", role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle("設定")
        .confirmationDialog("記録をすべて消しますか？", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("消す", role: .destructive) { store.resetAll() }
        } message: {
            Text("連続日数と、問題ごとの記録が消えます。")
        }
    }
}
