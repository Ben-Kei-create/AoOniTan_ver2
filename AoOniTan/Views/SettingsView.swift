import SwiftUI
import StoreKit
import UserNotifications

/// 設定。よく触るものだけを上に、めったに触らないものは「記録と問題について」へ。
struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @EnvironmentObject private var adConsent: AdConsentManager
    @Environment(QuestionBank.self) private var bank
    @Environment(Purchases.self) private var purchases
    @State private var notificationDenied = false

    var body: some View {
        @Bindable var store = store
        Form {
            Section("学び方") {
                Toggle("フリガナ", isOn: $store.showRuby)
                Toggle("英語の例文", isOn: $store.showEnglish)
            }

            Section {
                Toggle("夜に青オニがせかす", isOn: $store.reminderOn)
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
                Text("終えた日は来ません。")
            }

            Section("広告") {
                if purchases.isAdFree {
                    Label("広告は消えています。ありがとう！", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Ao.deep)
                } else {
                    Button {
                        Task { await purchases.buy() }
                    } label: {
                        HStack {
                            Text("広告を消す（買い切り）")
                            Spacer()
                            if let product = purchases.removeAdsProduct {
                                Text(product.displayPrice).foregroundStyle(Ao.inkSoft)
                            }
                        }
                    }
                    .disabled(purchases.isWorking)
                }
                if let message = purchases.message {
                    Text(message).font(.footnote).foregroundStyle(Ao.inkSoft)
                }
            }

            Section {
                NavigationLink("記録と問題について") { SettingsMoreView() }
            }
        }
        .navigationTitle("設定")
        .task { await purchases.loadProduct() }
        .task {
            // iPhone の設定で通知を切っていたら、開くたびに知らせる
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationDenied = store.reminderOn && settings.authorizationStatus == .denied
        }
        .onChange(of: store.reminderOn) { _, on in
            Task {
                if on {
                    let ok = await Reminder.requestPermission()
                    notificationDenied = !ok
                    if !ok { store.reminderOn = false }
                } else {
                    notificationDenied = false
                }
                AppSync.refresh(bank: bank, store: store)
            }
        }
        .onChange(of: store.reminderHour) { _, _ in AppSync.refresh(bank: bank, store: store) }
    }
}

/// めったに触らない設定
private struct SettingsMoreView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(QuestionBank.self) private var bank
    @EnvironmentObject private var adConsent: AdConsentManager
    @Environment(Purchases.self) private var purchases
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        Form {
            Section {
                TextField("シェアに出る名前（空でもOK）", text: $store.nickname)
            } header: {
                Text("シェアの名前")
            }
            Section {
                Label("お守り \(store.charms)つ", systemImage: "shield.lefthalf.filled")
            } header: {
                Text("青い炎のお守り")
            } footer: {
                Text("1日休んでも、青い炎の連続日数を守ってくれます。\(ProgressStore.charmEvery)日続くと1つもらえます（持てるのは\(ProgressStore.charmMax)つ）。")
            }
            Section {
                Text("同じ Apple アカウントの iPhone で、記録が自動でそろいます（iCloud）。")
                Text("問題は公的な資料と照らし合わせて、順次確かめています。おかしな問題を見つけたら教えてください。")
            }
            .font(.footnote)
            .foregroundStyle(Ao.inkSoft)
            Section {
                Button("購入を復元") {
                    Task { await purchases.restore() }
                }
                .disabled(purchases.isWorking)
                if adConsent.privacyOptionsRequired {
                    Button("広告のプライバシー設定") {
                        Task { await adConsent.presentPrivacyOptionsFormIfRequired() }
                    }
                }
            }
            Section {
                Button("記録をすべて消す", role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle("記録と問題について")
        .confirmationDialog("記録をすべて消しますか？", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("消す", role: .destructive) {
                store.resetAll()
                AppSync.refresh(bank: bank, store: store)   // ウィジェットの連続日数も消す
            }
        } message: {
            Text("連続日数と、問題ごとの記録が消えます。")
        }
    }
}
