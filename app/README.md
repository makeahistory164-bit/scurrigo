# SCURRIGO

Flutter 製の GPS ランニングアプリです。Phase 3 では「RUN START → GPS記録 → RUN REPLAY → サマリー → コレクション」に加えて、初回オンボーディング、設定、プライバシーポリシー、RUNデータ書き出しまでを iOS 先行で実装しています。

## 起動手順

```sh
export PATH="$HOME/development/flutter/bin:$PATH"
cd /Users/yaritahiroshi/自作アプリ/scurrigo/app
flutter run -d "iPhone 17 Pro"
```

解析はプロジェクトパスの日本語名により `flutter analyze` がクラッシュするため、次を使います。

```sh
export PATH="$HOME/development/flutter/bin:$PATH"
dart analyze
flutter test
flutter build ios --simulator --no-codesign
```

## iOS Simulator で位置をシミュレートする

1. iPhone 17 Pro Simulator でアプリを起動します。
2. `RUN START` を押し、位置情報の許可を求められたら許可します。
3. Simulator のメニューから `Features > Location > Custom Location...` を開きます。
4. 緯度・経度を少しずつ変えて入力すると、RUN中画面に軌跡が追加されます。
5. `FINISH` を押すと GPS 購読を停止し、数値サマリーより先に RUN REPLAY を自動再生します。
6. サマリーで天気を選ぶと、天気と追加バッジ判定が保存されます。`コレクションへ` で RUN COLLECTION を開けます。

コマンドで単一点を送る場合は、起動中の Simulator に対して次を使えます。

```sh
xcrun simctl location booted set 35.681236,139.767125
```

## Phase 3 の画面と導線

- 初回起動時に位置情報の説明画面を表示します。`はじめる` でOSの権限ダイアログを呼び、`あとで` では権限を要求せずホームへ進みます。
- ホーム右上の歯車から `設定` を開けます。
- 設定では、位置情報の許可状態、km固定の単位表示、プライバシーポリシー、RUNデータ書き出し、自分の記録、全データ削除、アプリ情報、オープンソースライセンスを確認できます。
- `自分の記録` には、総RUN数、累計距離、初回RUN日、2回目のRUN有無、初回から7日以内の再RUN有無、RUN REPLAY再生回数を表示します。
- プライバシーポリシーは `docs/privacy-policy.md` を生成元にして、アプリ内表示用のDart定数と `docs/privacy-policy.html` を生成しています。

## RUNデータの書き出しと取り出し方

設定から次の2種類を書き出せます。

- `RUNデータを書き出す（完全版）`: RUN、測位点、バッジ、天気を含むJSONです。ファイル名は `scurrigo-YYYYMMDD-HHmm.json` です。
- `RUNデータを書き出す（集計のみ）`: 緯度経度を含まないテスター共有用JSONです。ファイル名は `scurrigo-summary-YYYYMMDD-HHmm.json` です。

書き出したJSONはアプリのDocuments直下に置かれます。iPhone実機では次の順に取り出します。

```text
ファイル App → このiPhone内 → SCURRIGO → 書き出したJSONファイル
```

`share_plus` は使っていません。iOS側は `UIFileSharingEnabled` と `LSSupportsOpeningDocumentsInPlace` を有効にしています。

## 将来 MapRouteView を差し込む場所

Phase 2 でも地図タイルを使わず、`lib/features/replay/route_painter.dart` の `RouteView` 抽象と `PlainRouteView` だけで軌跡を描画しています。

`google_maps_flutter` を導入する場合は、同じ `RouteView` 境界に `MapRouteView` を追加し、次の呼び出し側を `PlainRouteView` から差し替えます。Phase 3 ではGCP APIキー待ちのため、地図タイルは入れていません。

- `lib/features/run/run_active_screen.dart`
- `lib/features/run/run_replay_screen.dart`
- `lib/features/collection/run_detail_screen.dart`

`RUN REPLAY` とカードサムネイルは FR-05-8 により地図タイルなしの抽象軌跡表現を維持する想定です。地図タイル表示が必要な画面だけ `MapRouteView` に切り替えてください。

## Phase 2 の画面と導線

- ホームから `コレクション` と `バッジ` を開けます。
- `RUN COLLECTION` は完了RUNを新しい順の2列グリッドで表示し、カード長押しで削除できます。
- RUNカードをタップすると `RUN DETAIL` を開き、距離・時間・平均ペース・天気・軌跡・獲得バッジ・REPLAY再生を確認できます。
- サマリー画面では ☀️ / 🌤 / ☔ / ❄️ から天気を自己申告できます。未選択のままでもRUNは保存済みです。
- 軌跡サムネイルはRUN保存時に `Documents/run_thumbnails/<runId>.png` へ生成し、`runs.thumbnail_path` に保存します。一覧表示ではこのPNGを読むだけです。

## キャラクター

絵は `lib/features/character/` にまとまっている。

| ファイル | 役割 |
| --- | --- |
| `pixel_sprite.dart` | 1文字＝1ピクセルの行データを矩形の並びに変換して描く。画像アセットも追加パッケージも使わない |
| `hamster_art.dart` | ハムスターのドット絵。**生成物なので手で編集しない**（元データは `scurrigo/design/pixel.py`） |
| `character.dart` | `Character`（正面1枚＋走行4コマ）とカタログ、`selectedCharacterProvider` |
| `character_view.dart` | `CharacterFront`（向きなし）と `CharacterRunner`（向きあり） |

向きを持たない場所（ホーム・サマリー・累計バナー・空状態）は `CharacterFront`、
進行方向を持つ場所（RUN REPLAY・RUNカード）は `CharacterRunner` を使う。
走行アニメは再生時間に依存させず、常に 8fps で 4 コマを回している。

### 2匹目を追加するとき

1. `scurrigo/design/pixel.py` に絵を足し、`hedgehog_art.dart` を生成する
2. `CharacterCatalog.all` に並べる
3. `runs` に `character_id`（TEXT, nullable）を足す。既存のRUNは NULL のままでよく、
   `CharacterCatalog.byId(null)` がハムスターに落ちるので移行はこれで済む
4. 選択UIと `settings` への保存を足す

呼び出し側のウィジェットは 1 から 4 のどれでも変更しなくてよい。
