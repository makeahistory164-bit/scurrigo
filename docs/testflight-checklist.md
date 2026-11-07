# SCURRIGO TestFlight 提出チェックリスト

対象：iOS 先行リリース（D-07）／ アプリ版数 1.0.0 (1)

---

## 0. 現状

コード側で必要なものは揃っています。残りは Apple のアカウント作業です。

| 項目 | 状態 |
| --- | --- |
| アプリアイコン（15サイズ・アルファなし） | 完了 |
| 表示名 `SCURRIGO` | 完了 |
| バージョン 1.0.0 (1) | 完了 |
| 位置情報の権限文言（`NSLocationWhenInUseUsageDescription`） | 完了 |
| バックグラウンド位置情報（`UIBackgroundModes: location`） | 完了 |
| ファイル共有（`UIFileSharingEnabled`） | 完了 |
| 輸出コンプライアンス（`ITSAppUsesNonExemptEncryption: false`） | 完了 |
| プライバシーポリシー本文とHTML | 完了 |
| iPhone 専用（`TARGETED_DEVICE_FAMILY = 1`）・縦向きのみ | 完了 |
| プライバシーマニフェスト（`ios/Runner/PrivacyInfo.xcprivacy`） | 完了（アップロード時の判定は要確認。下記 4） |
| 写真への保存の権限文言（`NSPhotoLibraryAddUsageDescription`） | 完了 |
| カメラの権限文言（`NSCameraUsageDescription`） | 完了 |
| バンドルID `com.scurrigo.scurrigo` | 要確認（下記 2-1） |

---

## 1. 先にやること（Apple登録の前でもできる）

### 1-1. 実機での実走テスト（NFR-04）

**TestFlightに出す前に、自分の端末で必ず1回は屋外を走ってください。**
Simulator では GPS の精度も消費電力も再現できません。

- 屋外で1km程度を実走し、記録距離の誤差が ±5% 以内か
- 途中でポケットに入れて画面を消しても記録が続くか
- 建物に入るなど GPS が途切れた状態で FINISH を押しても保存されるか
  （ここは過去にハングの不具合があった箇所です）
- カウントダウンの「中止」でホームへ戻り、RUN が残らないか
- SHARE YOUR RUN の画像を Instagram ストーリーズなどへ実際に渡し、
  文字が SNS 側のボタンと重ならないか

### 1-2. バッテリー消費テスト（NFR-02）

60分のRUNで端末バッテリーの消費が15%以下に収まるか。
設定 → バッテリー から SCURRIGO の消費割合を確認します。

### 1-3. プライバシーポリシーの公開

`docs/privacy-policy.html` を GitHub Pages に置き、URLを控えます。
App Store Connect で必須項目です。無料で、独自ドメインも要りません。

開発用リポジトリ `scurrigo` は非公開のままにし、公開用のリポジトリを別に作ります
（無料プランの GitHub Pages は公開リポジトリが必要です）。

1. GitHub に公開リポジトリを作る
2. `privacy-policy.html` を `index.html` としてコミット
3. Settings → Pages → Branch を `main` / `root` にして保存
4. `https://<ユーザー名>.github.io/<リポジトリ名>/` が公開URL

### 1-4. ポリシーの連絡先を埋める

連絡先は `docs/privacy-policy.md` の末尾に記入済みです。変更するときは同じ場所を書き換えます。
書き換えたら `app/` で `dart run tool/generate_privacy_policy.dart` を実行して、アプリ内表示とHTMLを再生成してください。

### 1-5. J-PlatPat での商標調査（D-03）

無料です。登録はしませんが、他人の権利を侵害していないことの確認は必須です。

- 「SCURRIGO」を検索。称呼「スカリゴ」「スクリゴ」も
- 区分は第9類（ダウンロード可能なソフトウェア）、第41類（ゲーム提供）、第42類（SaaS）
- あわせて App Store と Google Play で同名・類似名アプリを検索

---

## 2. Apple Developer Program 登録

年額 約15,000円。個人名義で登録できます。**身元確認に数日かかることがあります。**

### 2-1. バンドルIDの確定

現在 `com.scurrigo.scurrigo` です。**一度公開すると変更できません。**
所有ドメインの逆順にするのが通例なので、`scurrigo.com` を持っていないなら
`com.<あなたの識別子>.scurrigo` のような形にするか、このままにするか決めてください。
変更する場合は Xcode の Runner ターゲットで `PRODUCT_BUNDLE_IDENTIFIER` を変えます。

---

## 3. App Store Connect の入力内容

### 3-1. App Privacy（プライバシー）

**「データを収集している」を選び、次のとおり申告します。**

| 項目 | 回答 |
| --- | --- |
| データの種類 | 購入（購入履歴） |
| 用途 | アナリティクス、Appの機能 |
| ユーザーへの紐づけ | いいえ（匿名IDのみ） |
| トラッキング | いいえ |

RevenueCat が購入履歴を扱うためです（RevenueCat の Apple App Privacy の資料に準拠）。
位置情報とRUNの記録は端末外へ送信せず、広告SDK・分析SDK・クラッシュレポートSDKも組み込んでいません。

> この申告はプライバシーポリシーの記述と一致している必要があります。
> **将来 Google Maps を入れた場合、この申告の見直しが必要かどうかを再検討してください。**

### 3-2. 輸出コンプライアンス

`Info.plist` に `ITSAppUsesNonExemptEncryption = false` を設定済みなので、
アップロードのたびに質問されることはありません。
本アプリの通信は、Apple と RevenueCat との購入関連の HTTPS 通信だけです。

### 3-3. TestFlight のテスト情報

**ベータ版App の説明**

> 走ったGPSルートの上を、ハムスターが走るランニングアプリです。
> タイムを競うのではなく、走った記録を「冒険カード」として貯めていきます。
> 走った記録は端末内に保存され、外部へは送信されません。

**テストしてほしいこと**

> 1. 屋外で実際に走って、距離が体感と大きくずれていないか
> 2. RUN終了後に流れるハムスターのリプレイを、また見たいと思うか
> 3. コレクションにカードが増えることが、次に走る動機になるか
> 4. バッテリーの減り方が許容できるか
> 5. GPSが途切れる場所（屋内・地下・ビル街）で終了しても記録が残るか

**連絡先**：1-4 で決めたメールアドレス

### 3-4. App Review への情報（審査メモ）

> アカウント登録は不要で、起動後すぐに使えます。
> バックグラウンドの位置情報は、RUN 中に画面を消したり他のアプリへ移動しても
> 記録が途切れないようにするためだけに使います。RUN START から FINISH までの間以外は取得しません。
> 取得した位置情報は端末の外へ送信しません。
> カメラは、記録の共有画面（SHARE YOUR RUN）で背景の写真を撮影するときだけ使います。
> 撮影した写真は共有用画像の作成にだけ使い、保存や外部への送信はしません。
> なかまの App 内課金は、購入と復元を「なかま」画面（ホームの柵をタップ、または設定から）で確認できます。

### 3-5. スクリーンショット

`scurrigo/design/` のスクリーンショットは UI 刷新前のものなので使いません。
iPhone 6.9インチ（iPhone 17 Pro Max の Simulator で 1320×2868）で、
**実際に走った自然な数値の記録**を使って撮り直してください。

---

## 4. アップロード手順

```
export PATH="$HOME/development/flutter/bin:$PATH"
cd scurrigo/app
flutter build ipa
```

生成された `build/ios/ipa/*.ipa` を Xcode の Organizer か
Transporter で App Store Connect へアップロードします。

- 内部テスター（最大100人）：審査なしで即配信
- 外部テスター（最大10,000人）：初回のみ Beta App Review が必要（通常1〜2日）

まずは内部テスターで自分の端末に配信し、動作を確認してから外部へ広げてください。

アップロード後、Apple から `ITMS-91053` などプライバシーマニフェストの指摘メールが
届いていないか確認してください。`sqlite3.framework` がファイル日時とディスク容量の API を
使っているため、`PrivacyInfo.xcprivacy` で C617.1 と E174.1 を申告しています。

---

## 5. TestFlight に出さない判断をしている項目

| 項目 | 理由 |
| --- | --- |
| 地図タイル（Google Maps） | APIキー未発行。現状はネットワーク通信ゼロで、プライバシー申告が最も単純になる。テスターから要望が出てから入れる |
| Android版 | D-07 により iOS 先行。Google Play は個人アカウントで「12人×14日」のクローズドテストが必須 |
| アプリ内課金 | Phase 4 |
| ハリネズミ・モルモット | 検証前の投資はしない。解放条件つきの継続動機として Phase 4 で検討 |
