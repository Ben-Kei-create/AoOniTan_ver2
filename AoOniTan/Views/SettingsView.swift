import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @EnvironmentObject private var adConsent: AdConsentManager
    @Environment(QuestionBank.self) private var bank
    @Environment(Purchases.self) private var purchases
    @State private var notificationDenied = false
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
                Toggle("夜に青オニがせかしてくる", isOn: $store.reminderOn)
                if store.reminderOn {
                    Picker("時刻", selection: $store.reminderHour) {
                        ForEach(17..<24, id: \.self) { h in Text("\(h):00").tag(h) }
                    }
                }
                if notificationDenied {
                    Text("通知が切られています。iPhoneの「設定」→「通知」→ AoOniTan でオンにしてね。")
                        .font(.footnote)
                        .foregroundStyle(Ao.miss)
                }
            } header: {
                Text("通知")
            } footer: {
                Text("今日の青オニ戦を終えた日は来ません。")
            }
            Section {
                Toggle("書き取りは手で書いて答える", isOn: $store.handwriting)
            } header: {
                Text("書き取り")
            } footer: {
                Text("書いた字をiPhoneが読み取って判定します。読み取れないときは、答えと見くらべて自分で判定します。")
            }
            Section {
                if purchases.isAdFree {
                    Label("広告は消えています。ありがとう！", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Ao.deep)
                } else {
                    Button {
                        Task { await purchases.buy() }
                    } label: {
                        HStack {
                            Text("広告を消す")
                            Spacer()
                            if let product = purchases.removeAdsProduct {
                                Text(product.displayPrice).foregroundStyle(Ao.inkSoft)
                            }
                        }
                    }
                    .disabled(purchases.isWorking)
                }
                Button("購入を復元") {
                    Task { await purchases.restore() }
                }
                .disabled(purchases.isWorking)
                if let message = purchases.message {
                    Text(message).font(.footnote).foregroundStyle(Ao.inkSoft)
                }
            } header: {
                Text("広告を消す（買い切り）")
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
        .task { await purchases.loadProduct() }
        .onChange(of: store.reminderOn) { _, on in
            Task {
                if on {
                    let ok = await Reminder.requestPermission()
                    notificationDenied = !ok
                    if !ok { store.reminderOn = false }
                }
                AppSync.refresh(bank: bank, store: store)
            }
        }
        .onChange(of: store.reminderHour) { _, _ in AppSync.refresh(bank: bank, store: store) }
        .confirmationDialog("記録をすべて消しますか？", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("消す", role: .destructive) { store.resetAll() }
        } message: {
            Text("連続日数と、問題ごとの記録が消えます。")
        }
    }
}
