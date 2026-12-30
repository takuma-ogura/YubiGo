# YubiGo!

Macのトラックパッドのジェスチャーで、アプリ別のショートカットを実行できます。

## インストール

macOS 14以降とXcodeが必要です（Appleシリコン、Xcode 27.3で確認済み）。

**Code → Download ZIP** で取得し、展開先のターミナルで実行します。

```sh
bash scripts/bundle.sh && open -R '.build/release/YubiGo!.app'
```

1. Finderで選択されたアプリを「アプリケーション」に移して起動。
2. 「システム設定」→「プライバシーとセキュリティ」→「アクセシビリティ」でYubiGo!を許可。
3. メニューバーの手袋 → **ジェスチャー → ルール追加** で設定。

初回は[BetterTouchToolの対応ルール](docs/btt-migration.md)を自動で取り込みます。

更新するときは、YubiGo!を終了し、同じ手順でアプリを置き換えます。動かない場合は、アクセシビリティの許可を付け直してください。

[CLI設定](docs/agent.md) ・ [MIT License](LICENSE)
