# SCURRIGO Phase 1 実装ブリーフ

対象：開発ロードマップ **Phase 1｜コア体験の成立**
仕様の正典：`scurrigo/docs/requirements.md`（先に必ず読むこと）

---

## 0. ゴール

「走る → 軌跡ができる → ハムスターが走る → 終了体験」の一本を、**実機なしでもロジックを検証できる形**で成立させる。
Phase 1 の完了時点で、iOS Simulator 上で RUN を開始し、位置をシミュレートして軌跡を記録し、終了後にハムスターが軌跡上を走るリプレイを再生できること。

---

## 1. プロジェクト構成

- Flutterプロジェクト：`/Users/yaritahiroshi/自作アプリ/scurrigo/app`
- ドキュメント：`/Users/yaritahiroshi/自作アプリ/scurrigo/docs`（変更不要）
- `scurrigo/app` の外にあるファイルは変更しないこと。

### ディレクトリ方針

```
app/lib/
  main.dart
  app.dart
  core/
    geo/        geo_math.dart / route_filter.dart / douglas_peucker.dart / route_interpolator.dart
    format/     distance_format.dart / duration_format.dart / pace_format.dart
    replay/     replay_duration.dart
    adventure/  adventure_label.dart
  data/
    db/         database.dart（drift）/ tables.dart
    repository/ run_repository.dart
  features/run/
    location_service.dart        geolocatorの薄いラッパ（テスト用にinterface化）
    run_session_controller.dart  計測の状態機械（Riverpod）
    run_home_screen.dart         SC-02
    run_active_screen.dart       SC-03
    run_replay_screen.dart       SC-04
    run_summary_screen.dart      SC-05
  features/replay/
    route_painter.dart           軌跡のCustomPainter
    hamster_marker.dart          仮キャラの描画
  ui/theme.dart
app/test/  上記 core/ の各ユニットテスト
```

---

## 2. 実装する要件（このIDだけをやる）

### 純粋ロジック（テスト必須・ここが最重要）

| 要件 | 実装 |
| --- | --- |
| FR-03-5 | `GeoMath.distanceMeters(a, b)` Haversine式。`GeoMath.bearing(a, b)` も用意 |
| FR-03-3 | `RouteFilter`：水平精度 > 30m の点を除外 |
| FR-03-4 | `RouteFilter`：直前の有効点からの推定速度 > 8.0 m/s の点を除外 |
| FR-03-7 | `DouglasPeucker.simplify(points, epsilonMeters: 5)` |
| FR-06-2 | `RouteInterpolator`：累積距離ベースで t∈[0,1] → 座標。**測位点のインデックス基準にしないこと** |
| FR-06-5 | `RouteInterpolator` が進行方向の bearing も返す |
| FR-06-3 | `ReplayDuration.forDistance(meters)` → 6〜12秒。距離に対して対数スケールで単調増加し、両端でクランプ |
| FR-04-1 | `formatDistance(meters)` → `5.23 km` |
| FR-04-2 | `formatDuration(ms)` → `mm:ss`、1時間以上は `h:mm:ss` |
| FR-04-4 | `formatPace(secPerKm)` → `5'32" /km` |
| FR-04-3 | `RunTimer`：一時停止中の時間を積算しない |
| FR-10 | `AdventureLabel.forDistance(meters)` → 1km/3km/5km/10km/ハーフ/フル の文言 |

**テストは上記すべてに書くこと。** 境界値（0点・1点・2点、精度ちょうど30m、速度ちょうど8.0 m/s、距離0m、ハーフ21.0975km、フル42.195km）を必ず含める。

### 計測

| 要件 | 実装 |
| --- | --- |
| FR-02-1〜2 | ホームに RUN START。押下で測位開始しRUN中画面へ |
| FR-02-3 | FINISH は長押し1.5秒 or 確認ダイアログ |
| FR-02-5 | FINISH時に測位を必ず停止（`StreamSubscription` を確実にcancel） |
| FR-02-6 | 距離0m または 30秒未満は「記録が短すぎます」→ 保存/破棄を選ばせる |
| M-12 | 一時停止 / 再開 |
| FR-03-1〜2 | `LocationAccuracy.best`、`distanceFilter: 5`、最短1秒間隔 |
| FR-03-8 | 測位が10秒以上途切れたら「GPSを探しています」を表示 |
| FR-03-9 / NFR-07 | 測位点はDBへ逐次書き込み。起動時に `status = incomplete` のRUNがあれば復元/破棄を選ばせる |
| FR-04 | RUN中に距離・経過時間・平均ペースを表示 |

### リプレイと終了体験

| 要件 | 実装 |
| --- | --- |
| FR-06-1 | FINISH直後、**数値サマリーより先に**REPLAYを自動再生する。この順序は仕様の核なので崩さない |
| FR-06-4 | 進行に合わせて軌跡を描き足す（draw-on） |
| FR-06-6 | 再生終了後にサマリー（距離・時間・平均ペース・FR-10の冒険文言） |
| FR-06-7 | 「もう一度見る」で再生し直せる |
| FR-06-9 | 60fps目標。`AnimationController` + `CustomPainter` で実装し、毎フレームの再計算を避ける |

### データ

`requirements.md` 第7章の `runs` / `route_points` / `run_polyline_simplified` を drift で実装する。
`weather` 列も**この時点でスキーマに入れておく**（値の投入はPhase 2）。`badges` / `run_badges` はPhase 2なので不要。

---

## 3. 地図について（重要）

**Phase 1 では地図タイルを一切使わない。** `google_maps_flutter` はまだ入れないこと。

理由：Google Maps SDK のモバイル表示は無料と確定している（D-01）が、APIキーの発行はまだ行っていない。キー待ちで Phase 1 全体が止まるのを避ける。また FR-05-8 で「カードサムネイルとREPLAYは地図タイルを使わず軌跡だけを描く」と決めており、Phase 1 の可視化はこれで足りる。

**実装方針**：`RouteView` という抽象を1枚かませる。
- `PlainRouteView`（Phase 1で実装）：`CustomPainter` で軌跡・スタート/ゴール・ハムスターを描く。タイル無し、APIキー不要、オフラインで動く。
- `MapRouteView`（Phase 3で追加）：同じインタフェースで `google_maps_flutter` を使う。

呼び出し側（RUN中画面・REPLAY画面）は `RouteView` にだけ依存させ、差し替えでタイル表示に切り替えられる形にすること。

---

## 4. ハムスターの描画

D-04でアートは自作スプライトシートと決めているが、**まだ素材が無い**。
Phase 1 は仮のベクター描画（円＋耳＋しっぽ程度）で進め、`HamsterMarker` を差し替え可能な独立ウィジェットにしておくこと。進行方向に応じて左右反転する（FR-06-5）。アニメーションの見栄えを作り込む必要はない。

---

## 5. 権限まわり（最小限のみ）

SC-01の権限説明画面はPhase 3なので作らない。ただし実機/シミュレータで動かないと検証できないので、以下だけ行う。

- `Info.plist` に `NSLocationWhenInUseUsageDescription`（日本語文言）
- 権限未許可なら RUN START 時にダイアログで理由を出し、クラッシュさせない（FR-01-3の簡易版）
- **Androidの設定は今回不要**（D-07によりiOS先行）

---

## 6. やらないこと

RUN COLLECTION / RUNカード / バッジ / 天気の自己申告UI / データ書き出し / EXPLORE MAP / 課金 / Android対応 / SNS共有 / 地図タイル / オンボーディング画面 / 分析SDK。

---

## 7. 完了条件

1. `flutter analyze` が **0 issues**
2. `flutter test` が全パス（第2章「純粋ロジック」のテストがすべて存在すること）
3. `flutter build ios --simulator --no-codesign` が成功する
4. iOS Simulator で起動 → RUN START → 位置をシミュレート → FINISH → REPLAY再生 → サマリー、まで通しで動く
5. `app/README.md` に、起動手順・シミュレータでの位置シミュレート手順・Phase 3でMapRouteViewを差し込む場所を書く

---

## 8. 規約

- UI文言とコード内コメントは日本語。識別子・ファイル名は英語。
- 状態管理は Riverpod。計測ロジックはUIから独立させ、`LocationService` はインタフェース化してテストからfakeを注入できるようにする。
- `dart format` 準拠。
- パッケージを追加したい場合は勝手に増やさず、理由を添えて報告すること。
