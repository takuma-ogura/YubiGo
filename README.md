<div align="center">

<img src="docs/images/icon.png" width="112" alt="YubiGo! app icon">

# YubiGo!

**Rest a finger. Tap beside it. You're on the next tab.**

Free, open-source trackpad gestures for Mac.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-f05d32) ![Swift 6](https://img.shields.io/badge/Swift-6-f05d32) [![MIT License](https://img.shields.io/badge/license-MIT-f05d32)](LICENSE)

<img src="docs/images/demo.webp" width="880" alt="Illustrated demo with mock apps: resting one finger and tapping beside it moves between browser tabs, a three-finger tap switches apps, and tapping beside a resting finger skips songs">

<sub>An illustrated demo with mock apps, timed by YubiGo!'s own gesture recognizer. Chrome tab switching is preset; you add the other two shortcuts yourself.</sub>

</div>

## Features

- **Switch tabs with a TipTap.** That's the gesture above: rest a finger, then tap to its right or left. It's preset for Chrome.
- **Your own shortcuts.** Assign a keyboard shortcut to TipTaps, multi-finger taps and swipes, corner clicks and more, for one app or all of them.
- **See what fired.** A glow beside the cursor shows the gesture that just ran. Change its color or turn it off in Settings (the gear icon).
- **Fewer accidental taps.** TipTaps pause while you type or when a palm-sized touch is detected.
- **Adjustable speed.** Set the trackpad cursor from 1× to 15×. It starts at 1.8×; choose 1× for the normal macOS speed. Scroll speed is separate and also affects mice.
- **BetterTouchTool import.** On first launch, if BetterTouchTool has compatible trackpad or Magic Mouse gestures, they are copied and used instead of the presets. BetterTouchTool's data is never changed.
- **Local only.** No account, no telemetry, no network requests.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png">
  <img src="docs/images/settings-light.png" width="520" alt="The Gestures tab in YubiGo!, with example TipTap rules for Google Chrome">
</picture>
<br>
<sub>Example rules for Chrome. The two-finger ones are not preset.</sub>
</div>

## Install

You need macOS 14 or later and Xcode 27.3 or later. The Command Line Tools alone are not enough. Tested on Apple silicon.

```sh
git clone https://github.com/takuma-ogura/YubiGo.git
cd YubiGo
bash scripts/bundle.sh && open -R '.build/release/YubiGo!.app'
```

1. Move **YubiGo!** to Applications and open it.
2. Allow it in **System Settings → Privacy & Security → Accessibility**. YubiGo! needs this to read input and send shortcuts. What you type is never saved or sent anywhere.
3. Open two or more tabs in Chrome, rest one finger on the trackpad, and tap to its right.

The presets also include three-finger swipes and a three-finger tap that work in every app. Click the glove in the menu bar to edit them or add your own in the **Gestures** tab.

**Updating:** right-click the glove and choose **Quit**, run `git pull`, then build and replace the app. macOS may treat the new build as a different app. If gestures stop working, remove YubiGo! from the Accessibility list and add it again.

**Uninstalling:** turn off **Launch at Login** in Settings, quit YubiGo!, delete the app, and remove it from the Accessibility list. To erase its settings too, run `defaults delete com.ogura.metal`.

## Good to know

- YubiGo! reads finger positions through Apple's private MultitouchSupport framework, so a macOS update could break it.
- Quit BetterTouchTool and other cursor-speed apps while YubiGo! is running. They can conflict.
- You can also control it from the terminal. This is off by default. See the [CLI guide](docs/agent.md) and [BetterTouchTool migration notes](docs/btt-migration.md) (both in Japanese).

*Yubi* (指) is Japanese for *finger*. YubiGo! is not affiliated with BetterTouchTool or Yubico.

If it saves you a few clicks, a star helps other people find it. Bugs and ideas are welcome in [Issues](https://github.com/takuma-ogura/YubiGo/issues).

[MIT License](LICENSE)

<sub>Demo credits: pages from [Wikipedia](https://en.wikipedia.org/wiki/Kinkaku-ji) (CC BY-SA 4.0; [photo](https://commons.wikimedia.org/wiki/File:Golden_Pavilion_Kinkaku-ji_water_mirror_2024.jpg) by Nacaru, CC BY-SA 4.0), [ESA/Webb](https://esawebb.org/images/weic2205a/) (NASA, ESA, CSA, STScI; CC BY 4.0), [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL), The Met and GitHub. Paintings from The Met's Open Access collection. The sites shown are not affiliated with this project.</sub>
