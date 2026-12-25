# AoOniTan 申請メモ

- Bundle ID：com.fumiakiMogi777.AoOniTan
- バージョン 1.0（ビルド 1）、iPhone のみ、iOS 17.0 以上、縦向き
- 暗号：独自の暗号なし（Info.plist の ITSAppUsesNonExemptEncryption = NO）
- 課金：非消耗型 com.fumiakiMogi777.AoOniTan.removeads（広告を消す）
- 広告：AdMob（バナー、UMP の同意画面、ATT）
- データ：端末と iCloud キー値ストアに学習記録。開発者のサーバーなし
- ストア文面・年齢制限・プライバシーの答え：docs/store/aoonitan.yaml（asc-submit の apps/aoonitan.yaml にそのまま置ける）
- プライバシーポリシーとサポートの文面のたたき台：docs/store/privacy.md、support.md

## 本人がすること（ここから先はクラウドではできない）
1. Xcode で SPM を2つ足す（docs/BUILD.md 5章）：GoogleMobileAds、GoogleUserMessagingPlatform
2. Xcode でウィジェットのターゲットを足し、アプリとウィジェットに App Group group.com.fumiakiMogi777.AoOniTan（docs/BUILD.md 6章）
3. Signing & Capabilities に iCloud（Key-value storage）と App Groups を足す
4. 実機かシミュレーターでビルドして、1日ぶん遊んで確かめる
5. App Store Connect で新規 App を作る（Bundle ID com.fumiakiMogi777.AoOniTan、名前「AoOniTan 青オニの漢字」）
6. 課金アイテム「広告を消す」を作り、値段を決める
7. AdMob の管理画面で、アプリを App Store のアプリとつなぐ（公開後）。app-ads.txt は GiveTeX に既にある
8. ~~GiveTeX に /apps/aoonitan/ のページ（紹介・サポート・プライバシー）を公開する~~ 済み（2026-12-25、本番公開）
9. スクショ（6.9インチ 1320x2868）を5枚と、課金の審査用スクショを用意する
10. App のプライバシーを AdMob の申告ガイドで確かめて入力する
11. アーカイブしてアップロードし、審査に出す（asc-submit を使う場合は docs/store/aoonitan.yaml を apps/ へ）

## 名前について
「漢検」「漢字検定」は使っていない（他団体の商標のため）。説明文の最後に、検定の団体とは関係ないことを書いた。
