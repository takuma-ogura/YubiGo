# YubiGo! を ybgo で設定する

Mac で YubiGo! を通常どおり使う場合、このページの設定は不要。CLI から操作したいときだけ、アプリに同梱の `ybgo` を使う。接続を受け付けるのは `--enable-agent` 付きで起動したセッションに限られる。

## 接続を有効にする

YubiGo! が起動中なら、メニューバーのアイコンを右クリックして「終了」を選ぶ。入力の二重処理を防ぐため、通常版と Dev 版（`scripts/dev.sh` でビルドする開発版）を同時に起動しない。

環境変数の `METAL_AGENT_TOKEN` やバンドル ID の `com.ogura.metal` にある `metal` は、YubiGo! の以前の名称。互換性のために残している。

専用のターミナルで以下を実行する。PATH の変更はこのシェルだけに適用される。シェルの設定ファイルの編集や、別途 CLI のインストールは不要。

```sh
export PATH='/Applications/YubiGo!.app/Contents/Resources/bin':"$PATH"
export METAL_AGENT_TOKEN="$(/usr/bin/openssl rand -hex 32)"
ybgo --enable-agent &
```

Dev 版を使う場合は、上の `export PATH` の行を次のように変更する。

```sh
export PATH="$HOME"'/Applications/YubiGo! Dev.app/Contents/Resources/bin':"$PATH"
```

## 設定を確認・変更する

メニューバーにアイコンが表示されたら、同じターミナルで実行する。`ybgo help` はアプリ停止中でも使える。変更前に `ybgo status` の `bundleID` で接続先を確認する。

```sh
ybgo help
ybgo status
ybgo settings.get
```

例えば、カーソル速度を 2.5 に変更し、Safari 用のルールを一覧する。

```sh
ybgo settings.set '{"cursorSpeed":2.5}'
printf '%s\n' '{"appBundleID":"com.apple.Safari"}' | ybgo rules.list -
```

引数には JSON オブジェクトを渡す。`-` を指定すると標準入力を EOF まで読む。機密情報や大きなプロファイルは標準入力で渡す。標準出力は 1 回につき 1 行の JSON。成功時は `{"ok":true,"result":...}` と終了コード 0、失敗時は `{"ok":false,"error":"..."}` と終了コード 1 が返る。

[コマンド一覧と使用例](agent-commands.md) にルールの編集やプロファイルの移行方法を掲載している。PATH を変更せずに使う場合は、同じトークンを設定したシェルで実行ファイルを直接指定できる。

```sh
YUBIGO='/Applications/YubiGo!.app/Contents/MacOS/YubiGo!'
"$YUBIGO" --enable-agent &
# メニューバーにアイコンが表示されたら実行
"$YUBIGO" --cli status
```

## 接続と終了

- 同じ macOS ユーザーのプロセス同士で Unix ドメインソケットを使う。接続には双方で一致する 32 文字以上のランダムなトークンが必要。トークンはシェルの子プロセスにも渡るため、信頼できるプロセスだけを起動し、チャット、Issue、ログには貼らない。
- 接続できないときは起動フラグ、トークン、アプリの版を確認する。通常版、Dev 版、SwiftPM の単体実行ファイルは接続先が異なる。設定用コマンドは停止中のアプリを自動起動しない。入力の制御には macOS のアクセシビリティ許可が必要。
- 通信の上限は 1 メッセージ 16 MiB。15 秒でタイムアウトした場合、操作が適用済みの可能性があるため、再試行前に状態を確認する。
- 終了時は YubiGo! を終了し、ターミナルで `unset METAL_AGENT_TOKEN` を実行する。通常起動やログイン時の起動で接続が自動的に有効になることはない。
