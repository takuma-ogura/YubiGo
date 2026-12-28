# YubiGo!

YubiGo! は、トラックパッドのジェスチャーでキーボードショートカットを実行するMacアプリです。アプリ別の割り当てや、カーソル・スクロール速度の調整もできます。

## ビルドと起動

macOS 14以降とSwift 6.2以降が必要です。

```sh
bash scripts/bundle.sh
open '.build/release/YubiGo!.app'
```

初回は「システム設定」→「プライバシーとセキュリティ」→「アクセシビリティ」でYubiGo!を許可してください。

メニューバーの手袋アイコンをクリックし、「ジェスチャー」→「ルール追加」でショートカットを設定します。

[BetterTouchToolからの移行](docs/btt-migration.md) · [CLIでの設定](docs/agent.md)
