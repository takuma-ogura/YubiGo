# YubiGo! の設定コマンド

[起動と接続の手順](agent.md) に従うと、起動中の YubiGo! の設定を `ybgo` から変更できる。
コマンド名の後に JSON 引数を指定する。標準入力から渡すときは JSON の位置に `-` を指定する。

```sh
ybgo help
ybgo status
ybgo settings.get
ybgo settings.set '{"cursorSpeed":2.5,"scrollSpeedV":1.25,"language":"japanese"}'
ybgo rules.list '{"appBundleID":"com.google.Chrome","enabled":true}'
```

成功時は `{"ok":true,"result":...}`、失敗時は `{"ok":false,"error":"..."}` が返る。書き込み前に `status` の `bundleID` で対象を確認する。
`status` の `profileLoadFailed` が true の場合は、保存データを保護するため `rules.*`、`profile.*`、`btt.*` を拒否する。

## 状態と設定

| コマンド | 引数と結果 |
| --- | --- |
| `help` | コマンド名と使い方の一覧 |
| `status` | バンドル ID、前面アプリ、アクセシビリティ許可、読み込み状態（`profileLoadFailed`）、ルールとスクロール補正の件数 |
| `catalog` | 使用可能なジェスチャー、修飾キー、ショートカットキー、デバイス、アクション例 |
| `settings.get` | 設定をまとめて取得 |
| `settings.set` | 変更する設定を1つ以上指定。変更後の設定を返す |

`cursorSpeed` は 1〜15、`scrollSpeedV` と `scrollSpeedH` は 1〜99.99。
`showInDock` と `launchAtLogin` は真偽値。ログイン項目は macOS の許可が必要な場合がある。
`showGestures` は真偽値で、反応した操作をカーソルのそばに光で示す「ジェスチャーを表示」のオン・オフ。`gestureColor` は `orange`、`yellow`、`green`、`blue`、`purple`、`pink` のいずれか。
`language` は `system`、`japanese`、`english` のいずれか。範囲外の値や未知の設定名があるときは変更しない。

## ルール

```sh
ybgo rules.add '{
  "rule": {
    "appName":"Safari","appBundleID":"com.apple.Safari",
    "gesture":"tipTapRight","touchDevice":"trackpad",
    "action":{"keyboardShortcut":{"_0":["control","tab"]}},
    "isEnabled":false
  }
}'
```

`appName`、`appBundleID`、`gesture`、`action` が必要。全アプリ共通は `appName:"Global"`、`appBundleID:"BT.G"`。
`id` は省略時に UUID を生成し、`requiredModifiers` は空配列、`isEnabled` は true が初期値。
専用のトリガー条件は `configuration` に設定する。既存の設定例は `rules.get` で確認できる。
ジェスチャーと異なる発火条件、空のキーボードショートカットやキー列は指定できない。
スクリプトを含むルールは、そのまま保持するか、無効化・削除できる。CLI から新規・変更済みのスクリプトを有効化したり、無効化したものを再び有効化したりすることはできない。
トラックパッドと Magic Mouse のスクロールには修飾キーが必要。
マウス操作の `clickCount` は 1〜100、`modifiers` は修飾キーだけを指定する。

| コマンド | JSON 引数 |
| --- | --- |
| `rules.list` | 省略可。絞り込みは `appBundleID`、`gesture`、`enabled` の任意の組み合わせ |
| `rules.get` | `{"id":"UUID"}` |
| `rules.add` | `{"rule":{...}}` |
| `rules.update` | `{"id":"UUID","changes":{"action":{"appSwitcher":{}}}}` |
| `rules.enable` | `{"id":"UUID","enabled":true}` |
| `rules.copy` | `{"fromAppBundleID":"com.google.Chrome","targetAppName":"Safari","targetAppBundleID":"com.apple.Safari"}`。1件だけなら `fromAppBundleID` の代わりに `id` を渡す |
| `rules.delete` | `{"id":"UUID"}` |

`rules.update` は指定したフィールドだけを置き換える。入れ子のオブジェクトは丸ごと指定する。
`configuration` と `touchDevice` は null で解除でき、ジェスチャーの変更時にも指定がなければ解除される。
`rules.copy` はコピー先の同一入力を残し、追加したルールの新しい UUID を `ids` に返す。

`targetedShortcut` では対象アプリが起動中で一意に決まる必要がある。例は `{"targetedShortcut":{"_0":["command","keyT"],"target":"com.apple.Safari","activate":true}}`。

## 通常版と Dev 版の間で移す

`profile.export` は `rules` と `scrollModifiers` を含むプロファイルを返す。速度などは `settings.get` で別途取得できる。
`profile.import` は `profile` と `mode` が必須。`merge` は既存の UUID・入力を優先して未登録分を追加する。
`replace` は全ルールとスクロール補正を置き換える。`profile` に `scrollModifiers` が必須。自動バックアップはないため、先に `profile.export` で現在の設定を別ファイルへ保存しておく。

カーソル制御が重複するため、通常版と Dev 版は同時に起動しない。以下は `jq`（未導入なら別途インストールする）で Dev 版から通常版へルールを移す例。

1. Dev 版だけを起動し、Dev 版の `ybgo` で `bundleID` が `com.ogura.metal.dev` であることを確認して書き出す。

   ```sh
   ybgo status
   ybgo profile.export | jq -e 'select(.ok).result' > dev-profile.json
   ```

2. 書き出しが成功したら、メニューバーのアイコンを右クリックして Dev 版を終了する。[接続手順](agent.md) に従い、通常版に切り替えて起動する。
3. 同じディレクトリで通常版の `ybgo` を使う。`bundleID` が `com.ogura.metal` であることを確認してマージする。

   ```sh
   ybgo status
   jq -e '{mode:"merge",profile:.}' dev-profile.json | ybgo profile.import -
   ybgo rules.list
   ```

## BetterTouchTool からの移行

```sh
ybgo btt.preview
ybgo btt.apply
jq -e '{preset:.,overwrite:true}' preset.json | ybgo btt.preview -
```

`preset` を省略すると YubiGo! が既定の BTT データベースを読む。ファイルから移す場合は JSON オブジェクトまたは配列を `preset` に渡す。
`btt.preview` は書き込まずに集計する。`added`、`retained`、`replaced`、`removed`、`disabled`、`skipped`、`conflicts` と `issues` を確認する。対応範囲は [BetterTouchTool の設定を取り込む](btt-migration.md) を参照。
`btt.apply` は同じ引数で移行内容を再計算して保存する。既存ルールが優先され、競合を BTT 側の設定で上書きするには適用時にも `overwrite:true` が必要。
