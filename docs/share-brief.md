# SHARE YOUR RUN（MVP）実装ブリーフ

対象：RUN 結果を SNS 共有用の静止画（9:16）にして、iOS の共有シートで渡す機能
デザイン：`scurrigo/design/share-rough/` の各 `.dc.html`（ラフ。寸法・配色・文言の正典）
前提：UI リニューアル（docs/ui-renewal-brief.md）、カウントダウン、ハムスターの名前づけは実装済み（未コミット）

---

## 0. 方針

- **MVP は静止画のみ。** 動画（v1.1）、動画背景（v1.2）、特別テンプレート（v1.3）は今回やらない。
- **新しいパッケージを追加しない。** 写真選択と共有シートは Swift のプラットフォームチャネルで自前実装する。
- **通信ゼロのまま。** 共有はユーザーが共有シートで選んだ先へ OS が渡すだけ。アプリから外部へ送信しない。
- 既存の計測・DB・バッジ判定のロジックは触らない。

---

## 1. ユーザーフロー

1. RUN FINISH → REPLAY → サマリー
2. サマリーの「SHARE YOUR RUN」（leaf の主ボタン）で共有の編集画面へ（`fullscreenDialog`）
3. 背景を選ぶ：写真（PHPicker）／標準（草原）
4. レイアウトを選ぶ：軌跡が主役／数値が主役
5. 表示項目を選ぶ：距離・時間・ペース・日付・名前・バッジ
6. Privacy Share はデフォルト ON（スイッチで OFF にできる）
7. 「共有する」→ 1080×1920 の PNG を生成 → iOS 共有シート（Instagram・TikTok・「画像を保存」など）

入口は3つ：
- サマリー画面の「SHARE YOUR RUN」ボタン（`Summary.dc.html`）。既存の「もう一度見る」「コレクションへ」は下に2列の副ボタンとして並べる
- RUN 詳細画面のナビゲーションバー右側に共有アイコン（`CupertinoIcons.share`）。既存のゴミ箱アイコンの左
- コレクションのカード長押しのアクションシートに「共有」を追加（「このRUNを削除」の上。`CollectionMenu.dc.html`）

---

## 2. 共有画像（`Main.dc.html` / `ShareStandard.dc.html`）

- 論理サイズ 360×640 で組み、`RepaintBoundary.toImage(pixelRatio: 3)` で 1080×1920 に書き出す
- **セーフゾーン**：SNS の UI が重なるので、文字・数値・ロゴは上端 14%（〜90px）と下端 20%（〜128px）を避ける。背景・草地・装飾は入ってよい
- 共有画像では軌跡に**スタート・ゴールの印を描かない**
- ブランドは右下に小さく「🐹 SCURRIGO」（ハムスター正面 20px ＋ 11px w900 字間 2.4）。広告文言・DL 誘導は入れない
- 時刻は出さない。日付は `yyyy.MM.dd`

### レイアウト A：軌跡が主役（写真背景の既定）
- 背景：写真を `BoxFit.cover`。その上に `rgba(18,20,16,0.28)` を一面に重ねて文字を読みやすくする
- 軌跡：白 6px、外側に `rgba(10,12,8,0.35)` 11px の縁取り。ゴール端（＝トリミング後の終点）に走るハムスター（進行方向で左右反転）
- 数値：白。距離 76px w900 ＋「KM」、時間とペース 20px w800、名前チップ「ころ と走った」・バッジチップ（白 22% の半透明、角丸 999）、日付

### レイアウト B：数値が主役（標準背景の既定）
- 背景：sky（生成り）＋下部に草地の帯（既存の `GrassBand` を流用してよい）
- 上から「ころ と走った冒険」→ 距離 96px → 時間・ペースの小カード2つ → grass 地のカードに leaf の軌跡＋ハムスター → 日付と SCURRIGO
- 写真背景でもレイアウト B を選べる。そのとき文字は白、カードは半透明にするなど読めるようにする

### 表示項目
- 距離・時間・ペース・日付・名前・バッジをそれぞれ ON/OFF。既定は全部 ON、ただしバッジはそのRUNで獲得したものがあるときだけ ON
- 名前は `characterNameProvider`、バッジは `earnedBadgesByRunProvider`（そのRUNの分）
- すべて OFF でも軌跡とハムスターとブランドは残る

### 色の規則
- アプリ UI 側の sun（ひまわり色）は RUN START と FINISH 専用のまま。編集画面のボタンは leaf
- 共有画像の中のバッジチップも sun を使わない（白の半透明）

---

## 3. Privacy Share（`Privacy.dc.html`）

純粋関数として `lib/core/share/privacy_trim.dart` に置き、単体テストを書く。

- 入力：`List<List<GeoPoint>>`（RUN の軌跡セグメント。`details.simplifiedSegments`、空なら `[details.validPoints]`）
- 全セグメントをつなげた道のりの**先頭から D、末尾から D を描かない**
  - D = min(200m, 全長 × 15%)
  - 切る位置は線分上を補間した点にする（点を丸ごと落とすだけにしない）
  - セグメントの切れ目をまたいでもよい。結果が空のセグメントは落とす
- 全長 0、または点が 1 つ以下なら空を返す（画像は軌跡なしで作れること）
- Privacy Share OFF のときは元の軌跡をそのまま使う。**OFF でも時刻は出さない**（日付のみ）
- 写真のメタデータ：Swift 側で選んだ写真を `UIImage` に読み、長辺 2160px に縮小して JPEG で一時ファイルへ書き直す（EXIF・位置情報は引き継がれない）。出力 PNG は Flutter が描いた新しい画像
- 地図・地名は元から描かない（`PlainRouteView` 系の描画のみ）

---

## 4. iOS ネイティブ（`app/ios/Runner/AppDelegate.swift`）

既存の `scurrigo/application_directory` と同じ書き方で、チャネル `scurrigo/share` を追加する。
新しい Swift ファイルを足す場合は `project.pbxproj` への登録が必要になるので、**AppDelegate.swift の中に書く**のが安全。

| メソッド | 引数 | 戻り値 | 内容 |
| --- | --- | --- | --- |
| `pickPhoto` | なし | `String?`（一時ファイルのパス。キャンセルは null） | `PHPickerViewController`（画像のみ、1枚）。写真ライブラリの許可は不要。長辺 2160px に縮小、JPEG 0.9 で `NSTemporaryDirectory()` に保存 |
| `shareImage` | `{path: String}` | `bool`（共有を完了したか） | `UIActivityViewController` に PNG のファイル URL を渡す。iPad 用に `popoverPresentationController` の sourceView を設定 |

- 表示元の ViewController は key window の rootViewController から最前面の presented を辿って取る
- Info.plist に `NSPhotoLibraryAddUsageDescription`（例：「SHARE YOUR RUN で作った画像を写真に保存するために使用します。」）を追加
- Dart 側は `lib/data/platform/share_service.dart` に `ShareService`（interface）と `MethodChannelShareService`、`shareServiceProvider` を置き、テストで差し替えられるようにする

---

## 5. Dart 側の構成（目安）

- `lib/core/share/privacy_trim.dart` … §3
- `lib/features/share/share_options.dart` … 背景・レイアウト・表示項目・Privacy の状態（不変クラス＋`copyWith`）
- `lib/features/share/share_card.dart` … 360×640 の共有画像ウィジェット（A/B）。`RouteDrawingData` と既存の描画を流用し、白い軌跡・印なしの描画が必要なら `RoutePainter` / `RoutePalette` に**後方互換で**オプションを足す（既存の呼び出しとサムネイル生成の見た目を変えない）
- `lib/features/share/share_editor_screen.dart` … 編集画面（`Editor.dc.html`）。上にプレビュー（共有画像を縮小表示）、背景のセグメント、写真を選び直すボタン、レイアウト2択、項目チップ、Privacy Share のスイッチ（`CupertinoSwitch`）、「共有する」
- 書き出しは一時ディレクトリへ PNG を書いて `shareImage` に渡し、終わったら消す
- 書き出し中は「共有する」をローディング表示にし、二重押しを防ぐ
- 写真の選択をキャンセルしたら背景は直前のまま。写真が未選択で「写真」を選んだら picker を開く

UI は既存の部品（`ScurrigoColors`, `ScurrigoPrimaryButton(tone: leaf)`, `ScurrigoChip`, `ScurrigoSectionLabel`, `ScurrigoGroupedSection`, `showScurrigoAlert` 等）を使い、HIG に沿う（タップ領域 44pt 以上、Dynamic Type で崩れない、VoiceOver のラベル、ダークモード）。共有画像そのものは書き出し結果を一定にするため、ダークモードや文字サイズ設定の影響を受けないようにする（`MediaQuery` の textScaler を固定するなど）。

---

## 6. プライバシーポリシー

`lib/legal/privacy_policy_text.dart` は**編集しない**。代わりに追記の文案を `docs/share-privacy-policy-draft.md` に書く（共有機能があること、Privacy Share が何をするか、共有はユーザー操作で OS の共有シート経由で行われ、アプリは送信しないこと、写真はアプリ内で画像として使うだけで保存・送信しないこと）。

---

## 7. 触らないこと

- 計測、DB スキーマ、バッジ判定、書き出し（JSON エクスポート）
- `hamster_art.dart`、`nature_art.dart`、`privacy_policy_text.dart`（生成物・本文）
- **`dart format` を `lib` 全体に掛けない。** 変更したファイルだけに掛ける（上の3ファイルが書き換わるため）
- git の commit / push はしない

---

## 8. テスト

- `privacy_trim`：200m 切る／短い RUN は 15% で頭打ち／線分途中の補間／セグメントをまたぐ／全長 0・1点・空
- `ShareOptions` の既定値（Privacy ON、バッジは獲得時のみ ON）
- 編集画面のウィジェットテスト：`ShareService` を差し替え、「共有する」で `shareImage` が1回呼ばれる、項目チップの切り替え、Privacy スイッチの初期値 ON
  - drift の監視ストリームは fake async にタイマーを残すので、名前は `characterNameProvider.overrideWithValue(...)`、バッジも provider を上書きして固定値にする（`test/features/run/run_replay_screen_test.dart` 参照）
- 既存の 79 件がすべて通ること。落ちたテストは消さずに原因を確認して直す

---

## 9. 環境

- `export PATH="$HOME/development/flutter/bin:$PATH"`
- **`flutter analyze` は使わない**（日本語パスでクラッシュする）。`dart analyze` を使う
- Riverpod 2.6.1（3.x の API を使わない）
- 変更は `app/` 配下と `docs/share-privacy-policy-draft.md` のみ

## 10. 完了条件

1. `dart analyze` が No issues
2. `flutter test` が全パス
3. `flutter build ios --simulator --no-codesign` が成功
4. 最後に、変更したファイルの一覧と、ブリーフから外れた判断（あれば）を報告する
