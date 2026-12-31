<div align="center">

<img src="docs/images/icon.png" width="112" alt="YubiGo! app icon">

# YubiGo!

Trigger keyboard shortcuts with Mac trackpad gestures.

English | [日本語](README.ja.md)

<a href="docs/images/CREDITS.md"><img src="docs/images/demo.webp" width="880" alt="Resting one finger and tapping beside it switches browser tabs, a three-finger tap switches apps, and tapping beside a resting finger skips songs"></a>

</div>

## Features

- **Custom gestures**: Assign keyboard shortcuts to taps, swipes, corner clicks, and more, per app or across all apps. Global three-finger swipes and a three-finger tap are included by default.
- **TipTap**: Rest one finger on the trackpad and tap to its left or right to run a shortcut. It won't trigger while you type or rest your palm on the trackpad. Chrome tab switching works out of the box.
- **Cursor and scroll speed**: Adjust trackpad cursor speed from 1× to 15× (default 1.8×; 1× is standard macOS speed). Scroll speed applies to both trackpads and mice.
- **BetterTouchTool migration**: Compatible BetterTouchTool gestures are imported automatically on first launch, skipping YubiGo!'s presets. See the [migration guide](docs/btt-migration.md) (in Japanese).

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png">
  <img src="docs/images/settings-light.png" width="520" alt="The Gestures tab in YubiGo!, with example TipTap rules for Google Chrome">
</picture>
</div>

## Install

Requires macOS 14+, Swift 6.3+, and Command Line Tools. Tested on Apple silicon.

```sh
git clone https://github.com/takuma-ogura/YubiGo.git
cd YubiGo
bash scripts/bundle.sh && open -R '.build/release/YubiGo!.app'
```

1. Move **YubiGo!** to Applications and open it.
2. Allow YubiGo! in **System Settings → Privacy & Security → Accessibility**. This is needed to read input and send shortcuts. Nothing you type is saved or sent. YubiGo! makes no network requests and collects no telemetry.

### Uninstall

Turn off **Launch at Login**, quit YubiGo!, delete the app, and remove it from Accessibility. To clear saved preferences, run `defaults delete com.ogura.metal`.

## Notes

- YubiGo! can conflict with BetterTouchTool and other cursor-speed apps.
- A CLI is included, disabled by default. See the [CLI guide](docs/agent.md) (in Japanese).

## License

[MIT](LICENSE)
