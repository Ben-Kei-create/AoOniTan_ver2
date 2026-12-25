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
「合計 2302問」と出て、どの級も網羅が100%なら OK。原稿（`Content/*.txt`）を直したら `--check` なしで実行すると `AoOniTan/Resources/questions.json` が作り直されます。

## 3. Xcode で開く
`AoOniTan.xcodeproj` を開きます。プロジェクトは `AoOniTan` フォルダをまるごと読みこむ形式なので、追加したファイルは自動で入ります（XcodeGen は不要）。

1. スキーム `AoOniTan`、シミュレーターの iPhone を選んで ⌘B。
2. ⌘R で起動して確認：
   - ホーム：級（10級〜2級）を横にスクロールして切り替えられる
   - 「今日の青オニ戦」→10問。問題文にフリガナ、その下に英語の例文が出る
   - 読み問題：答え合わせのあと、青い字の上に読みが出る
   - 誤字訂正：文中のまちがった字をタップ → 正しい字を選ぶ
   - 結果：青いマスの並びと「結果をシェア」。ホームのカードも結果表示に変わる
   - 道場：9つの間（形ごと）に入れる
   - なかま：シェアした文字列を貼りつけると今日の順位に並ぶ
   - 設定：学び方（フリガナ・英語）、通知、広告。名前・お守り・復元・記録の消去は「記録と問題について」の中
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

## 6. ウィジェット（ホーム画面の「今日の1問」）

1. Xcode の File > New > Target… > **Widget Extension**。Product Name は `AoOniTanWidget`、「Include Configuration App Intent」と「Include Live Activity」はチェックを外す。「Activate」は Activate でよい。
2. ターミナルで、自動で作られたファイルを差しかえる：
   ```
   cd /Applications/AoOniTan
   rm AoOniTanWidget/*.swift
   cp WidgetExtension/AoOniTanWidget.swift AoOniTanWidget/
   ```
3. ターゲット AoOniTanWidget の General > Minimum Deployments を **iOS 17.0**、Supported Destinations を iPhone だけにする。
4. Signing & Capabilities で、**AoOniTan と AoOniTanWidget の両方**に「App Groups」を足し、`group.com.fumiakiMogi777.AoOniTan` にチェック。
5. アプリを一度開くと、ウィジェットに今日の1問と連続日数が出る。ウィジェットをタップすると、今日の青オニ戦がすぐ始まる（終えた日はホーム）。

## 7. 夜の通知

設定 →「夜に青オニがせかす」をオンに（今日の青オニ戦の結果画面からもワンタップでオンにできる）すると、通知の許可を聞く。Xcode 側の作業はなし。その日の青オニ戦を終えた日は来ない。

## 8. 広告を消す（買い切り）

- App Store Connect の「アプリ内課金」で、**非消耗型**の商品を作る。製品IDは `com.fumiakiMogi777.AoOniTan.removeads`（変えるときは `AoOniTan/Features/Purchases.swift` の `removeAdsID` も同じに）。値段と表示名は本人が決める。
- シミュレーターで試すとき：File > New > File… > StoreKit Configuration File で同じ製品IDの非消耗型を足し、Product > Scheme > Edit Scheme > Run > Options の StoreKit Configuration にそのファイルを選ぶ。
- 設定画面に「広告を消す（値段）」、「記録と問題について」の中に「購入を復元」が出る。買うと広告バーが消える。

## 9. 単体テスト（AoOniTanTests）

テストのコードは AoOniTanTests/ にあります（Swift Testing、約110個）。テスト用のターゲットはまだプロジェクトにないので、一度だけ足します。

1. Finder で AoOniTanTests フォルダを、いったん AoOniTanTests_src などの名前に変える（Xcode が同じ名前のフォルダを作るため）
2. Xcode の File > New > Target > iOS「Unit Testing Bundle」。Testing System は Swift Testing、Product Name は AoOniTanTests、Target to be Tested は AoOniTan
3. 自動で作られた AoOniTanTests.swift を消し、AoOniTanTests_src の8ファイルを新しい AoOniTanTests フォルダへ移す（Target Membership は AoOniTanTests だけ）
4. テストターゲットの設定をアプリに合わせる：Swift Language Version 5、Default Actor Isolation は MainActor、iOS 17.0
5. iPhone のシミュレーターを選んで ⌘U

テストは iCloud の記録を一時的に退避して戻します。念のため、本人の実機ではなくシミュレーターで動かしてください。

問題データのテストは、Mac でも `python3 Scripts/test_content.py` で動きます。GitHub に push すると、同じテストが自動で走ります（.github/workflows/content.yml）。

## 10. 申請前に本人がすること
- `PRODUCT_BUNDLE_IDENTIFIER` が仮（devplaceholder…）なので、正式なものに変える（例：`com.fumiakiMogi777.AoOniTan`）。
- アプリアイコンを入れる（`ArtworkPrompts/IMAGE_LIST.md` の1）。
- 問題の照合（`docs/KANJI_TO_CHECK.md`）。級ごとの配当漢字の一覧は、公式の級別漢字表（2020年2月発表）と一覧サイトで照合済み。問題文そのもの（読み・部首・熟語の構成など）は未照合。
- 対応は iPhone のみ（iOS 17.0 以上、縦向き）。iPad・Mac・Vision Pro 向けの設定は外してある。
