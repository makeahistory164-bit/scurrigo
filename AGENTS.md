# SCURRIGO — エージェント向けルール

共通ルール: `../harness/AGENTS.shared.md`（Codex）／ `../CLAUDE.md`（Claude）。セキュリティ基準: `../harness/SECURITY.md`。

## 最初に読むもの
- `docs/handover.html` と `docs/requirements.md` — 全体像と要件。
- 機能ごとのブリーフ: `docs/*-brief.md`（既存）。新しい指示書は `docs/spec/NNN-*.md`、完了メモは `docs/handoff/NNN-*.md`、監査結果は `docs/review/`。
- デザインは `design/`（寸法・配色・文言の正典）。
- Flutter のプロジェクトは `app/`。

## コマンド
- 検証: `../harness/check.sh .`（dart analyze）／ `../harness/check.sh . --full`（＋ flutter test）
- `flutter` は PATH にない: `~/development/flutter/bin/flutter`
- **`flutter analyze` は使わない**（パスに日本語があると解析サーバーが落ちる）。代わりに `dart analyze` を使う。
- テストは `app/test/`。ロジックを足したらテストも足す。

## 方針
- **通信ゼロ。**アプリから外部へ送信する処理を加えない。共有は OS の共有シートに渡すだけ。
- **新しいパッケージを追加しない。**必要なものは Swift のプラットフォームチャネルで自前実装する方針（指示書で許可されたときを除く）。
- DB（drift）のスキーマを変えるときは `schemaVersion` を上げ、マイグレーションを書き、既存のデータが消えないことをテストで確かめる。

## セキュリティ上の注意
- 位置情報と RUN の軌跡は個人情報。共有画像の Privacy Share を既定で ON にする設計（`docs/share-brief.md`）を崩さない。
- 権限の説明（`Info.plist` の `NS*UsageDescription`：位置情報、カメラ、写真）を増やしたり変えたりするときは、人間に確認する。
- 課金（`purchases_flutter`）の解放は entitlement で判定する。購入情報を読み込めないときは解放しない。
