# AoOniTan 画像生成リスト

2026-12-24 に、1〜4（アイコン・すまし顔・驚き顔・笑顔）と6（起動画面）を本人が作って入れました。
入っているアセット：AppIcon、AoOniSmug、AoOniShocked、AoOniHappy、LaunchFlame（起動画面の炎を切り出したもの）、LaunchBackground（起動画面の色）。
まだないのは 5（級ごとのキャラ）と 7（スクリーンショット）です。

共通の指定：青を基調（#1F66F5 / #0F2E85 / #5CA8FF）、白い背景か透明、ゆるくてシュールな表情、太めの線。実在のキャラクターや商品に似せない。

| # | アセット名 | 大きさ | 内容 | プロンプト例 |
| --- | --- | --- | --- | --- |
| 1 | AppIcon | 1024×1024 | アプリアイコン。青オニの顔のアップ、2本の白いツノ、すました目つき | A flat vector app icon of a cute blue oni (Japanese ogre) face with two small white horns and a deadpan, slightly smug expression, centered, deep blue gradient background (#1F66F5 to #0F2E85), bold rounded outlines, no text |
| 2 | AoOni_smug | 512×512（透明） | 通常・ボケ顔（ホーム、ざんねん時） | Full-body chibi blue oni character with two white horns, half-closed smug eyes, tiny smirk, standing with arms crossed, flat vector, transparent background |
| 3 | AoOni_shocked | 512×512（透明） | 正解されて驚く顔 | Same blue oni character, eyes wide open and round, mouth in a small "o", sweat drop, flat vector, transparent background |
| 4 | AoOni_happy | 512×512（透明） | 全問正解・連続日数 | Same blue oni character laughing with closed happy eyes, holding a small blue flame, flat vector, transparent background |
| 5 | AoOni_g3 / AoOni_p2 / AoOni_g2 | 512×512（透明）×3 | 級ごとのキャラ：3級=やさしい兄貴（タオルを首に）、準2級=ツッコミ芸人（ハリセン）、2級=毒舌の先輩（メガネとスーツ） | Same blue oni character as (a) a friendly big brother with a towel around the neck / (b) a comedian holding a paper fan for retorts / (c) a sharp-tongued senior in glasses and a suit, flat vector, transparent background |
| 6 | Launch_Bluefire | 1290×2796 | 起動画面用。夜空の濃い青に小さな青い炎 | Minimal vertical illustration of a small blue flame on a deep navy night background, lots of empty space, flat vector |
| 7 | Screenshot_1〜5 | 1290×2796 | App Store のスクリーンショット下地。①今日の青オニ戦 ②シュールな例文と英語 ③誤字にツッコむ ④なかまの結果 ⑤道場 | 実機のスクリーンショットに、青い帯と見出し（例：「笑ってるうちに、漢字が身につく。」）を重ねる |

アイコンだけは Xcode の AppIcon（Assets に AppIcon セットを作り 1024 の1枚を入れる）にしてください。
