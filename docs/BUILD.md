# AoOniTan ビルド手順（Mac）

クラウドの作業環境では Xcode を動かせないため、**まだ一度もビルドしていません**。Mac で次を行ってください。

## 1. main を取ってくる
初めてなら：
```sh
git clone https://github.com/Ben-Kei-create/AoOniTan_ver2.git
cd AoOniTan_ver2
```
すでに手元にあるなら：
```sh
cd AoOniTan_ver2
git checkout main
git pull origin main
```

## 2. 問題データを確かめる（任意）
```sh
python3 Scripts/build_content.py --check
```
「合計 124問」と出れば OK。原稿（`Content/*.txt`）を直したら `--check` なしで実行すると `AoOniTan/Resources/questions.json` が作り直されます。

## 3. Xcode で開く
`AoOniTan.xcodeproj` を開きます。プロジェクトは `AoOniTan` フォルダをまるごと読みこむ形式なので、追加したファイルは自動で入ります（XcodeGen は不要）。

1. スキーム `AoOniTan`、シミュレーターの iPhone を選んで ⌘B。
2. ⌘R で起動して確認：
   - ホーム：級（3級・準2級・2級）を切り替えられる
   - 「今日の青オニ戦」→10問。問題文にフリガナ、その下に英語の例文が出る
   - 読み問題：答え合わせのあと、青い字の上に読みが出る
   - 誤字訂正：文中のまちがった字をタップ → 正しい字を選ぶ
   - 結果：青いマスの並びと「結果をシェア」。ホームのカードも結果表示に変わる
   - 道場：9つの間（形ごと）に入れる
   - なかま：シェアした文字列を貼りつけると今日の順位に並ぶ
   - 設定：名前、フリガナ・英語の表示切り替え
3. エラーが出たら、エラー文をそのまま貼ってもらえれば直します。

## 4. 複数の端末で記録をそろえる（iCloud）
記録は iCloud のキー値ストア（`NSUbiquitousKeyValueStore`）にも保存しています。端末間で同期させるには：
1. ターゲット AoOniTan → Signing & Capabilities → ＋Capability → **iCloud**
2. **Key-value storage** にチェック

これをしなくてもアプリは動きます（記録はその端末だけに残ります）。

## 5. 広告（AdMob のバナー）
ホームと道場の画面の下に広告バーが出ます（問題を解く画面には出しません）。
コードは入れてありますが、Google の SDK はまだ入っていないので、Xcode で一度だけ追加してください。追加するまでは広告なしで動きます。

1. Xcode のメニュー File → Add Package Dependencies…
2. 右上の検索に `https://github.com/googleads/swift-package-manager-google-mobile-ads.git` を入れ、Add Package。表示された **GoogleMobileAds** を AoOniTan ターゲットに追加
3. 同じように `https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git` を追加し、**GoogleUserMessagingPlatform** を AoOniTan ターゲットに追加
4. ⌘B → ⌘R。シミュレーター（Debug）では Google のテスト広告が出ます。本番の広告ユニットはリリースビルドだけで使います。

- アプリID：`ca-app-pub-4859622277330192~3126409403`（`Config/Info.plist` の GADApplicationIdentifier）
- バナー：`ca-app-pub-4859622277330192/6036798729`（`AoOniTan/Ads/AdBannerView.swift`）
- 同意（ヨーロッパ向けの同意画面など）は Google の UMP で出します。AdMob の管理画面の「プライバシーとメッセージ」で、GDPR のメッセージを作っておくと表示されます。
- 公開前に、AdMob の管理画面でこのアプリをストアのアプリとリンクし、開発者サイトに app-ads.txt を置く必要があります。

## 6. 申請前に本人がすること
- `PRODUCT_BUNDLE_IDENTIFIER` が仮（devplaceholder…）なので、正式なものに変える（例：`com.fumiakiMogi777.AoOniTan`）。
- アプリアイコンを入れる（`ArtworkPrompts/IMAGE_LIST.md` の1）。
- 問題の照合（`docs/KANJI_TO_CHECK.md`）。級の配当は記憶をもとに入れてあり、公的資料で確かめていません。
- 対応は iPhone のみ（iOS 17.0 以上、縦向き）。iPad・Mac・Vision Pro 向けの設定は外してある。
