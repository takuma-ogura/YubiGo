<div align="center">

<img src="docs/images/icon.png" width="112" alt="YubiGo! のアプリアイコン">

# YubiGo!

トラックパッドのジェスチャーでキーボードショートカットを実行する Mac アプリです。

[English](README.md) | 日本語

<a href="docs/images/CREDITS.md"><img src="docs/images/demo.webp" width="880" alt="1本の指を置いたままとなりをタップするとブラウザのタブが移り、3本指タップでアプリが切り替わり、置いた指のとなりをタップすると曲が送られる"></a>

</div>

## 機能

- **ジェスチャーの割り当て**: タップ、スワイプ、角のクリックなどにキーボードショートカットを割り当てられます。アプリ別に設定でき、全アプリ共通の3本指スワイプと3本指タップが最初から入っています。
- **TipTap**: 指を1本置いたまま、その右か左をタップしてショートカットを実行できます。文字の入力中や手のひらが触れている間は働きません。Chrome では最初からタブを切り替えられます。
- **カーソルとスクロールの速度**: トラックパッドのカーソル速度を1〜15倍で調整できます（初期値は1.8倍、1倍が macOS の通常です）。スクロールの速さはトラックパッドとマウスの両方に効きます。
- **BetterTouchTool からの移行**: 初回起動時に BetterTouchTool の対応ジェスチャーがあれば自動で取り込みます。その場合、YubiGo! の初期設定は入りません。詳細は [BetterTouchTool からの移行](docs/btt-migration.md)にあります。

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png">
  <img src="docs/images/settings-light.png" width="520" alt="YubiGo! のジェスチャー設定画面。Google Chrome 用の TipTap の設定例">
</picture>
</div>

## インストール

macOS 14 以降、Swift 6.3 以降、Command Line Tools が必要です。Apple シリコンの Mac で動作を確認しています。

```sh
git clone https://github.com/takuma-ogura/YubiGo.git
cd YubiGo
bash scripts/bundle.sh && open -R '.build/release/YubiGo!.app'
```

1. **YubiGo!** を「アプリケーション」フォルダへ移して開きます。
2. **システム設定 → プライバシーとセキュリティ → アクセシビリティ**で YubiGo! を許可します。入力の読み取りとショートカットの送信に必要です。入力内容は保存も送信もせず、ネットワーク通信や利用状況の収集も行いません。

### アンインストール

設定の「ログイン時に起動」をオフにして YubiGo! を終了し、アプリとアクセシビリティの許可を削除します。設定も消す場合は `defaults delete com.ogura.metal` を実行します。

## 注意

- BetterTouchTool や、カーソルの速さを変える他のアプリとは競合することがあります。
- CLI からも操作できます。初期状態ではオフです。使い方は [CLI ガイド](docs/agent.md)にあります。

## ライセンス

[MIT](LICENSE)
